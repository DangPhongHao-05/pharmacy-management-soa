import asyncio
from datetime import date, datetime, timedelta
from typing import Any
from zoneinfo import ZoneInfo

from app.clients.core_client import CoreClient
from app.clients.sales_client import SalesClient
from app.config import Settings
from app.schemas.report import (
    BelowCostSaleItem,
    CategoryProfitItem,
    CategoryRevenueItem,
    ExpiryTierCounts,
    HourlyPointResponse,
    ImportPriceChangeItem,
    InventoryAnalyticsResponse,
    InventoryReportResponse,
    LoyaltyAnalyticsResponse,
    LoyaltyTopCustomerItem,
    MedicineProfitItem,
    MovementSummaryResponse,
    PaymentBreakdownItem,
    ProcurementAnalyticsResponse,
    ProfitAnalyticsResponse,
    ProfitSeriesPointResponse,
    ReorderSuggestionItem,
    ReportSummaryResponse,
    RevenuePointResponse,
    SalesAnalyticsResponse,
    SlowMovingItem,
    StaffPerformanceItem,
    SupplierBreakdownItem,
    TopMedicineResponse,
)

PAYMENT_METHOD_LABELS: dict[str, str] = {
    "CASH": "Tiền mặt",
    "BANK_TRANSFER": "Chuyển khoản",
    "CARD": "Thẻ",
    "E_WALLET": "Ví điện tử",
    "PAYOS": "VietQR PayOS",
}


def _parse_datetime(value: Any, tz: ZoneInfo) -> datetime | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        dt = value
    else:
        raw = str(value).strip()
        if not raw:
            return None
        if raw.endswith("Z"):
            raw = f"{raw[:-1]}+00:00"
        try:
            dt = datetime.fromisoformat(raw)
        except ValueError:
            return None

    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=tz)
    return dt.astimezone(tz)


def _is_counted_sale(sale: dict[str, Any], completed_only: bool) -> bool:
    status = str(sale.get("status") or "").upper()
    raw_pay_status = sale.get("paymentStatus")
    pay_status = str(raw_pay_status or "").upper()
    if status == "CANCELLED" or pay_status == "REFUNDED":
        return False
    if completed_only:
        if status != "COMPLETED":
            return False
        if raw_pay_status is not None and pay_status != "" and pay_status != "PAID":
            return False
    return True


def _to_float(value: Any) -> float:
    try:
        return float(value or 0)
    except (TypeError, ValueError):
        return 0.0


def _to_int(value: Any) -> int:
    try:
        return int(value or 0)
    except (TypeError, ValueError):
        return 0


class ReportService:
    def __init__(
        self,
        core_client: CoreClient,
        sales_client: SalesClient,
        settings: Settings,
    ) -> None:
        self._core = core_client
        self._sales = sales_client
        self._settings = settings

    def _current_time(self, now: datetime | None) -> datetime:
        tz = self._settings.tzinfo
        if now is None:
            return datetime.now(tz)
        if now.tzinfo is None:
            return now.replace(tzinfo=tz)
        return now.astimezone(tz)

    async def get_summary(
        self,
        headers: dict[str, str] | None = None,
        *,
        expiring_days: int = 90,
        low_stock_threshold: int = 50,
        completed_only: bool = True,
        now: datetime | None = None,
    ) -> ReportSummaryResponse:
        tz = self._settings.tzinfo
        current = self._current_time(now)
        today = current.date()
        month_start = today.replace(day=1)

        stocks, expiring, low_stock, sales = await asyncio.gather(
            self._core.get_stocks(headers),
            self._core.get_expiring_alerts(headers, days=expiring_days),
            self._core.get_low_stock_alerts(headers, threshold=low_stock_threshold),
            self._sales.list_sales_all(
                headers,
                from_date=month_start.isoformat(),
                to_date=today.isoformat(),
                max_pages=self._settings.max_sales_pages,
            ),
        )

        today_revenue = 0.0
        month_revenue = 0.0
        today_orders = 0

        for sale in sales:
            if not _is_counted_sale(sale, completed_only):
                continue
            created = _parse_datetime(sale.get("createdAt"), tz)
            if created is None:
                continue
            created_date = created.date()
            if created_date.year == today.year and created_date.month == today.month:
                price = _to_float(sale.get("totalPrice"))
                month_revenue += price
                if created_date.day == today.day:
                    today_revenue += price
                    today_orders += 1

        return ReportSummaryResponse(
            todayRevenue=round(today_revenue, 2),
            monthRevenue=round(month_revenue, 2),
            todayOrders=today_orders,
            totalMedicines=len(stocks),
            expiringSoonCount=len(expiring),
            lowStockCount=len(low_stock),
        )

    async def get_revenue_series(
        self,
        headers: dict[str, str] | None = None,
        *,
        days: int = 7,
        from_date: str | None = None,
        to_date: str | None = None,
        completed_only: bool = True,
        now: datetime | None = None,
    ) -> list[RevenuePointResponse]:
        tz = self._settings.tzinfo
        start_date, end_date, period_days = self._resolve_date_range(
            days=days, from_date=from_date, to_date=to_date, now=now
        )
        window_dates: list[date] = [
            start_date + timedelta(days=offset) for offset in range(period_days)
        ]

        sales, imports = await asyncio.gather(
            self._sales.list_sales_all(
                headers,
                from_date=start_date.isoformat(),
                to_date=end_date.isoformat(),
                max_pages=self._settings.max_sales_pages,
            ),
            self._core.get_import_receipts(headers, status="CONFIRMED"),
        )

        revenue_by_day: dict[date, float] = {d: 0.0 for d in window_dates}
        import_by_day: dict[date, float] = {d: 0.0 for d in window_dates}

        for sale in sales:
            if not _is_counted_sale(sale, completed_only):
                continue
            created = _parse_datetime(sale.get("createdAt"), tz)
            if created is None:
                continue
            sale_date = created.date()
            if sale_date in revenue_by_day:
                revenue_by_day[sale_date] += _to_float(sale.get("totalPrice"))

        for receipt in imports:
            status = str(receipt.get("status") or "").upper()
            if status != "CONFIRMED":
                continue
            created = _parse_datetime(receipt.get("createdAt"), tz)
            if created is None:
                continue
            receipt_date = created.date()
            if receipt_date in import_by_day:
                import_by_day[receipt_date] += _to_float(receipt.get("totalAmount"))

        return [
            RevenuePointResponse(
                label=f"{d.day}/{d.month}",
                revenue=round(revenue_by_day[d], 2),
                importCost=round(import_by_day[d], 2),
            )
            for d in window_dates
        ]

    async def get_top_medicines(
        self,
        headers: dict[str, str] | None = None,
        *,
        limit: int = 5,
        days: int = 30,
        completed_only: bool = True,
        now: datetime | None = None,
    ) -> list[TopMedicineResponse]:
        tz = self._settings.tzinfo
        current = self._current_time(now)
        today = current.date()
        start_date = today - timedelta(days=days - 1)

        sales = await self._sales.list_sales_all(
            headers,
            from_date=start_date.isoformat(),
            to_date=today.isoformat(),
            max_pages=self._settings.max_sales_pages,
        )

        counted_sales = [
            sale for sale in sales if _is_counted_sale(sale, completed_only)
        ]

        def _sort_key(sale: dict[str, Any]) -> tuple[float, int]:
            created = _parse_datetime(sale.get("createdAt"), tz)
            ts = created.timestamp() if created is not None else 0.0
            return (ts, _to_int(sale.get("id")))

        counted_sales.sort(key=_sort_key, reverse=True)
        selected_sales = counted_sales[: self._settings.max_detail_sales]

        # Avoid extra detail calls if upstream already embedded details.
        inline_details: list[dict[str, Any]] = []
        ids_to_fetch: list[int] = []
        for sale in selected_sales:
            raw_details = sale.get("details")
            if isinstance(raw_details, list):
                inline_details.append(sale)
            else:
                sale_id = _to_int(sale.get("id"))
                if sale_id > 0:
                    ids_to_fetch.append(sale_id)

        fetched_sales = await self._sales.get_sales_details_batch(
            headers,
            ids_to_fetch,
            concurrency=self._settings.detail_concurrency,
        )

        agg: dict[str, dict[str, Any]] = {}
        for sale in [*inline_details, *fetched_sales]:
            for detail in sale.get("details") or []:
                med_id = detail.get("medicineId")
                raw_name = detail.get("medicineName")
                name = (
                    str(raw_name).strip()
                    if raw_name and str(raw_name).strip()
                    else f"Thuốc #{med_id}"
                )
                key = str(med_id) if med_id is not None else name
                qty = _to_int(
                    detail.get("quantityBase")
                    if detail.get("quantityBase") is not None
                    else detail.get("quantity")
                )
                line_total = _to_float(detail.get("lineTotal"))

                if key not in agg:
                    agg[key] = {
                        "medicineName": name,
                        "soldQuantity": 0,
                        "revenue": 0.0,
                    }
                elif raw_name and str(raw_name).strip() and agg[key]["medicineName"].startswith("Thuốc #"):
                    agg[key]["medicineName"] = name

                agg[key]["soldQuantity"] += qty
                agg[key]["revenue"] += line_total

        ranked = sorted(
            agg.values(),
            key=lambda item: (item["revenue"], item["soldQuantity"]),
            reverse=True,
        )
        return [
            TopMedicineResponse(
                medicineName=item["medicineName"],
                soldQuantity=item["soldQuantity"],
                revenue=round(item["revenue"], 2),
            )
            for item in ranked[:limit]
        ]

    async def get_inventory_report(
        self,
        headers: dict[str, str] | None = None,
        *,
        expiring_days: int = 90,
        low_stock_threshold: int = 50,
    ) -> InventoryReportResponse:
        stocks, expiring, low_stock = await asyncio.gather(
            self._core.get_stocks(headers),
            self._core.get_expiring_alerts(headers, days=expiring_days),
            self._core.get_low_stock_alerts(headers, threshold=low_stock_threshold),
        )
        return InventoryReportResponse(
            totalMedicines=len(stocks),
            expiringSoonCount=len(expiring),
            lowStockCount=len(low_stock),
            expiringBatches=expiring,
            lowStockItems=low_stock,
        )

    def _resolve_date_range(
        self,
        *,
        days: int,
        from_date: str | None,
        to_date: str | None,
        now: datetime | None,
    ) -> tuple[date, date, int]:
        current = self._current_time(now)
        today = current.date()

        parsed_from = None
        parsed_to = None
        if from_date:
            try:
                parsed_from = date.fromisoformat(str(from_date).strip()[:10])
            except ValueError:
                parsed_from = None
        if to_date:
            try:
                parsed_to = date.fromisoformat(str(to_date).strip()[:10])
            except ValueError:
                parsed_to = None

        if parsed_from and parsed_to:
            if parsed_from > parsed_to:
                parsed_from, parsed_to = parsed_to, parsed_from
            return parsed_from, parsed_to, (parsed_to - parsed_from).days + 1

        end_date = parsed_to or today
        safe_days = max(1, days)
        start_date = end_date - timedelta(days=safe_days - 1)
        return start_date, end_date, safe_days

    async def _hydrate_sales_details(
        self,
        headers: dict[str, str] | None,
        sales: list[dict[str, Any]],
        tz: ZoneInfo,
    ) -> list[dict[str, Any]]:
        def _sort_key(sale: dict[str, Any]) -> tuple[float, int]:
            created = _parse_datetime(sale.get("createdAt"), tz)
            ts = created.timestamp() if created is not None else 0.0
            return (ts, _to_int(sale.get("id")))

        ordered = sorted(sales, key=_sort_key, reverse=True)
        selected = ordered[: self._settings.max_detail_sales]

        inline_sales: list[dict[str, Any]] = []
        ids_to_fetch: list[int] = []
        for sale in selected:
            if isinstance(sale.get("details"), list):
                inline_sales.append(sale)
            else:
                sale_id = _to_int(sale.get("id"))
                if sale_id > 0:
                    ids_to_fetch.append(sale_id)

        fetched = await self._sales.get_sales_details_batch(
            headers,
            ids_to_fetch,
            concurrency=self._settings.detail_concurrency,
        )
        return [*inline_sales, *fetched]

    async def get_sales_analytics(
        self,
        headers: dict[str, str] | None = None,
        *,
        days: int = 30,
        from_date: str | None = None,
        to_date: str | None = None,
        completed_only: bool = True,
        now: datetime | None = None,
    ) -> SalesAnalyticsResponse:
        tz = self._settings.tzinfo
        start_date, end_date, period_days = self._resolve_date_range(
            days=days, from_date=from_date, to_date=to_date, now=now
        )
        prev_end = start_date - timedelta(days=1)
        prev_start = prev_end - timedelta(days=period_days - 1)

        current_sales, prev_sales, stocks = await asyncio.gather(
            self._sales.list_sales_all(
                headers,
                from_date=start_date.isoformat(),
                to_date=end_date.isoformat(),
                max_pages=self._settings.max_sales_pages,
            ),
            self._sales.list_sales_all(
                headers,
                from_date=prev_start.isoformat(),
                to_date=prev_end.isoformat(),
                max_pages=self._settings.max_sales_pages,
            ),
            self._core.get_stocks(headers),
        )

        category_by_med: dict[int, str] = {}
        for st in stocks:
            mid = _to_int(st.get("medicineId"))
            if mid > 0:
                cat = str(st.get("categoryName") or "").strip() or "Chưa phân loại"
                category_by_med[mid] = cat

        gross_revenue = 0.0
        total_discount = 0.0
        net_revenue = 0.0
        completed_orders = 0
        pending_orders = 0
        cancelled_orders = 0
        unpaid_orders_count = 0
        unpaid_amount = 0.0
        loyalty_orders_count = 0
        counted_sales: list[dict[str, Any]] = []

        hourly_buckets: dict[int, dict[str, Any]] = {
            h: {"orders": 0, "revenue": 0.0} for h in range(24)
        }
        staff_agg: dict[int, dict[str, Any]] = {}

        for sale in current_sales:
            status = str(sale.get("status") or "").upper()
            pay_status = str(sale.get("paymentStatus") or "").upper()
            creator_id = _to_int(sale.get("creatorUserId"))
            subtotal = _to_float(sale.get("subtotal"))
            discount = _to_float(sale.get("discountAmount"))
            total_price = _to_float(sale.get("totalPrice"))
            if subtotal <= 0 and total_price > 0:
                subtotal = total_price + discount

            if creator_id > 0 and creator_id not in staff_agg:
                staff_agg[creator_id] = {
                    "username": None,
                    "orders": 0,
                    "cancelledOrders": 0,
                    "totalDiscount": 0.0,
                    "grossRevenue": 0.0,
                    "netRevenue": 0.0,
                }
            if creator_id > 0 and not staff_agg[creator_id]["username"]:
                raw_username = sale.get("creatorUsername")
                if isinstance(raw_username, str) and raw_username.strip():
                    staff_agg[creator_id]["username"] = raw_username.strip()

            if status == "CANCELLED":
                cancelled_orders += 1
                if creator_id > 0:
                    staff_agg[creator_id]["cancelledOrders"] += 1
                continue
            if status == "COMPLETED":
                completed_orders += 1
            else:
                pending_orders += 1

            if not _is_counted_sale(sale, completed_only):
                continue

            counted_sales.append(sale)
            gross_revenue += subtotal
            total_discount += discount
            net_revenue += total_price

            if pay_status != "PAID":
                unpaid_orders_count += 1
                unpaid_amount += total_price

            if sale.get("customerId") or sale.get("customerPhone"):
                loyalty_orders_count += 1

            created = _parse_datetime(sale.get("createdAt"), tz)
            if created is not None:
                hourly_buckets[created.hour]["orders"] += 1
                hourly_buckets[created.hour]["revenue"] += total_price

            if creator_id > 0:
                staff_agg[creator_id]["orders"] += 1
                staff_agg[creator_id]["totalDiscount"] += discount
                staff_agg[creator_id]["grossRevenue"] += subtotal
                staff_agg[creator_id]["netRevenue"] += total_price

        previous_net_revenue = sum(
            _to_float(s.get("totalPrice"))
            for s in prev_sales
            if _is_counted_sale(s, completed_only)
        )
        revenue_growth_pct: float | None = None
        if previous_net_revenue > 0:
            revenue_growth_pct = round(
                ((net_revenue - previous_net_revenue) / previous_net_revenue) * 100, 1
            )

        counted_count = len(counted_sales)
        aov = round(net_revenue / counted_count, 2) if counted_count > 0 else 0.0
        loyalty_rate = (
            round((loyalty_orders_count / counted_count) * 100, 1)
            if counted_count > 0
            else 0.0
        )

        hydrated = await self._hydrate_sales_details(headers, counted_sales, tz)

        med_agg: dict[str, dict[str, Any]] = {}
        cat_agg: dict[str, dict[str, Any]] = {}
        pay_agg: dict[str, dict[str, Any]] = {}

        for sale in hydrated:
            for detail in sale.get("details") or []:
                med_id = _to_int(detail.get("medicineId"))
                raw_name = detail.get("medicineName")
                name = (
                    str(raw_name).strip()
                    if raw_name and str(raw_name).strip()
                    else f"Thuốc #{med_id}"
                )
                key = str(med_id) if med_id > 0 else name
                qty = _to_int(
                    detail.get("quantityBase")
                    if detail.get("quantityBase") is not None
                    else detail.get("quantity")
                )
                line_total = _to_float(detail.get("lineTotal"))

                if key not in med_agg:
                    med_agg[key] = {"medicineName": name, "soldQuantity": 0, "revenue": 0.0}
                elif raw_name and str(raw_name).strip() and med_agg[key]["medicineName"].startswith("Thuốc #"):
                    med_agg[key]["medicineName"] = name
                med_agg[key]["soldQuantity"] += qty
                med_agg[key]["revenue"] += line_total

                cat_name = category_by_med.get(med_id, "Chưa phân loại")
                if cat_name not in cat_agg:
                    cat_agg[cat_name] = {"quantityBase": 0, "revenue": 0.0}
                cat_agg[cat_name]["quantityBase"] += qty
                cat_agg[cat_name]["revenue"] += line_total

            for payment in sale.get("payments") or []:
                p_status = str(payment.get("paymentStatus") or "").upper()
                if p_status != "PAID":
                    continue
                method = str(payment.get("method") or "UNKNOWN").upper()
                amount = _to_float(payment.get("amount"))
                if method not in pay_agg:
                    pay_agg[method] = {"transactions": 0, "amount": 0.0}
                pay_agg[method]["transactions"] += 1
                pay_agg[method]["amount"] += amount

        total_cat_rev = sum(v["revenue"] for v in cat_agg.values())
        category_breakdown = [
            CategoryRevenueItem(
                categoryName=cat_name,
                quantityBase=v["quantityBase"],
                revenue=round(v["revenue"], 2),
                sharePct=round((v["revenue"] / total_cat_rev) * 100, 1)
                if total_cat_rev > 0
                else 0.0,
            )
            for cat_name, v in sorted(
                cat_agg.items(), key=lambda kv: kv[1]["revenue"], reverse=True
            )
        ]

        total_pay_amt = sum(v["amount"] for v in pay_agg.values())
        payment_breakdown = [
            PaymentBreakdownItem(
                method=method,
                label=PAYMENT_METHOD_LABELS.get(method, method),
                transactions=v["transactions"],
                amount=round(v["amount"], 2),
                sharePct=round((v["amount"] / total_pay_amt) * 100, 1)
                if total_pay_amt > 0
                else 0.0,
            )
            for method, v in sorted(
                pay_agg.items(), key=lambda kv: kv[1]["amount"], reverse=True
            )
        ]

        top_medicines = [
            TopMedicineResponse(
                medicineName=item["medicineName"],
                soldQuantity=item["soldQuantity"],
                revenue=round(item["revenue"], 2),
            )
            for item in sorted(
                med_agg.values(),
                key=lambda x: (x["revenue"], x["soldQuantity"]),
                reverse=True,
            )[:10]
        ]

        staff_performance: list[StaffPerformanceItem] = []
        for uid, s in sorted(
            staff_agg.items(), key=lambda kv: kv[1]["netRevenue"], reverse=True
        ):
            orders = s["orders"]
            cancelled = s["cancelledOrders"]
            disc = s["totalDiscount"]
            gross = s["grossRevenue"]
            net = s["netRevenue"]
            reasons: list[str] = []
            if cancelled >= 3:
                reasons.append(f"Hủy {cancelled} đơn")
            if gross > 0 and (disc / gross) > 0.15:
                reasons.append(f"Giảm giá {round((disc / gross) * 100, 1)}%")
            staff_performance.append(
                StaffPerformanceItem(
                    userId=uid,
                    username=s["username"],
                    orders=orders,
                    cancelledOrders=cancelled,
                    totalDiscount=round(disc, 2),
                    netRevenue=round(net, 2),
                    averageOrderValue=round(net / orders, 2) if orders > 0 else 0.0,
                    isAnomaly=len(reasons) > 0,
                    anomalyReasons=reasons,
                )
            )

        return SalesAnalyticsResponse(
            fromDate=start_date.isoformat(),
            toDate=end_date.isoformat(),
            periodDays=period_days,
            grossRevenue=round(gross_revenue, 2),
            totalDiscount=round(total_discount, 2),
            netRevenue=round(net_revenue, 2),
            previousNetRevenue=round(previous_net_revenue, 2),
            revenueGrowthPct=revenue_growth_pct,
            completedOrders=completed_orders,
            pendingOrders=pending_orders,
            cancelledOrders=cancelled_orders,
            averageOrderValue=aov,
            unpaidOrdersCount=unpaid_orders_count,
            unpaidAmount=round(unpaid_amount, 2),
            loyaltyOrdersCount=loyalty_orders_count,
            loyaltyOrderRatePct=loyalty_rate,
            hourlyDistribution=[
                HourlyPointResponse(
                    hour=h,
                    label=f"{h:02d}h",
                    orders=hourly_buckets[h]["orders"],
                    revenue=round(hourly_buckets[h]["revenue"], 2),
                )
                for h in range(24)
            ],
            paymentBreakdown=payment_breakdown,
            categoryBreakdown=category_breakdown,
            topMedicines=top_medicines,
            staffPerformance=staff_performance,
        )

    async def get_inventory_analytics(
        self,
        headers: dict[str, str] | None = None,
        *,
        expiring_days: int = 90,
        low_stock_threshold: int = 50,
        sales_window_days: int = 30,
        now: datetime | None = None,
    ) -> InventoryAnalyticsResponse:
        tz = self._settings.tzinfo
        current = self._current_time(now)
        today = current.date()
        window_days = max(1, sales_window_days)
        window_start = today - timedelta(days=window_days - 1)

        stocks, expiring, low_stock, movements, sales = await asyncio.gather(
            self._core.get_stocks(headers),
            self._core.get_expiring_alerts(headers, days=expiring_days),
            self._core.get_low_stock_alerts(headers, threshold=low_stock_threshold),
            self._core.get_stock_movements(
                headers,
                from_date=window_start.isoformat(),
                to_date=today.isoformat(),
            ),
            self._sales.list_sales_all(
                headers,
                from_date=window_start.isoformat(),
                to_date=today.isoformat(),
                max_pages=self._settings.max_sales_pages,
            ),
        )

        # 4-tier expiry classification
        expired_cnt = 0
        d1_30 = 0
        d31_60 = 0
        d61_90 = 0
        tiered_batches: list[dict[str, Any]] = []
        for batch in expiring:
            days_left = _to_int(batch.get("daysUntilExpiry"))
            alert_level = str(batch.get("alertLevel") or "").upper()
            if alert_level == "EXPIRED" or days_left <= 0:
                tier = "EXPIRED"
                expired_cnt += 1
            elif days_left <= 30:
                tier = "D1_30"
                d1_30 += 1
            elif days_left <= 60:
                tier = "D31_60"
                d31_60 += 1
            else:
                tier = "D61_90"
                d61_90 += 1
            tiered_batches.append({**batch, "tier": tier})

        # Sales velocity for reorder suggestion & slow-moving items
        counted_sales = [s for s in sales if _is_counted_sale(s, False)]
        hydrated = await self._hydrate_sales_details(headers, counted_sales, tz)
        sold_by_med: dict[int, int] = {}
        for sale in hydrated:
            for detail in sale.get("details") or []:
                mid = _to_int(detail.get("medicineId"))
                if mid <= 0:
                    continue
                qty = _to_int(
                    detail.get("quantityBase")
                    if detail.get("quantityBase") is not None
                    else detail.get("quantity")
                )
                sold_by_med[mid] = sold_by_med.get(mid, 0) + qty

        out_of_stock_count = 0
        reorder_items: list[ReorderSuggestionItem] = []
        slow_moving: list[SlowMovingItem] = []

        for st in stocks:
            status = str(st.get("status") or "ACTIVE").upper()
            avail = _to_int(st.get("availableQuantity"))
            mid = _to_int(st.get("medicineId"))
            name = str(st.get("medicineName") or f"Thuốc #{mid}")
            base_unit = str(st.get("baseUnit") or "")
            sold = sold_by_med.get(mid, 0)

            if status == "ACTIVE" and avail <= 0:
                out_of_stock_count += 1

            avg_daily = sold / window_days
            if status == "ACTIVE" and sold > 0:
                days_left_val = round(avail / avg_daily, 1) if avg_daily > 0 else None
                if days_left_val is not None and days_left_val <= 14:
                    rec_status = "CRITICAL"
                elif days_left_val is not None and days_left_val <= 30:
                    rec_status = "WARN"
                else:
                    rec_status = "OK"
                reorder_items.append(
                    ReorderSuggestionItem(
                        medicineId=mid,
                        medicineName=name,
                        baseUnit=base_unit,
                        availableQuantity=avail,
                        avgDailySold=round(avg_daily, 2),
                        daysOfStockLeft=days_left_val,
                        status=rec_status,
                    )
                )
            elif status == "ACTIVE" and avail > 0 and sold == 0:
                slow_moving.append(
                    SlowMovingItem(
                        medicineId=mid,
                        medicineName=name,
                        baseUnit=base_unit,
                        availableQuantity=avail,
                        soldInWindow=0,
                    )
                )

        reorder_items.sort(
            key=lambda x: (x.daysOfStockLeft if x.daysOfStockLeft is not None else 999999)
        )
        slow_moving.sort(key=lambda x: x.availableQuantity, reverse=True)

        # Movement summary (RECALL / ADJUST)
        recall_events = 0
        recall_qty = 0
        recall_loss_value = 0.0
        adjust_events = 0
        adjust_net = 0
        for mv in movements:
            mtype = str(mv.get("movementType") or "").upper()
            qchange = _to_int(mv.get("quantityChange"))
            if mtype == "RECALL":
                recall_events += 1
                recall_qty += abs(qchange)
                total_cost_val = _to_float(mv.get("totalCostValue"))
                if total_cost_val <= 0:
                    total_cost_val = abs(qchange) * _to_float(mv.get("unitCost"))
                recall_loss_value += total_cost_val
            elif mtype == "ADJUST":
                adjust_events += 1
                adjust_net += qchange

        total_inv_value = sum(_to_float(st.get("inventoryValue")) for st in stocks)
        avail_inv_value = sum(_to_float(st.get("availableInventoryValue")) for st in stocks)
        expired_inv_value = sum(_to_float(st.get("expiredInventoryValue")) for st in stocks)

        expiring_inv_value = 0.0
        expired_batch_fallback_value = 0.0
        for batch in tiered_batches:
            b_val = _to_float(batch.get("stockValue"))
            if b_val <= 0:
                b_val = _to_float(batch.get("quantity")) * _to_float(batch.get("unitCost"))
            if batch.get("tier") == "EXPIRED":
                expired_batch_fallback_value += b_val
            else:
                expiring_inv_value += b_val

        if expired_inv_value <= 0 and expired_batch_fallback_value > 0:
            expired_inv_value = expired_batch_fallback_value

        return InventoryAnalyticsResponse(
            totalMedicines=len(stocks),
            outOfStockCount=out_of_stock_count,
            lowStockCount=len(low_stock),
            expiringSoonCount=len(expiring),
            totalInventoryValue=round(total_inv_value, 2),
            availableInventoryValue=round(avail_inv_value, 2),
            expiringInventoryValue=round(expiring_inv_value, 2),
            expiredInventoryValue=round(expired_inv_value, 2),
            expiryBuckets=ExpiryTierCounts(
                expired=expired_cnt,
                days1To30=d1_30,
                days31To60=d31_60,
                days61To90=d61_90,
            ),
            expiringBatches=tiered_batches,
            lowStockItems=low_stock,
            reorderSuggestions=reorder_items[:20],
            slowMovingMedicines=slow_moving[:20],
            movementSummary=MovementSummaryResponse(
                recallEvents=recall_events,
                recallQuantity=recall_qty,
                adjustEvents=adjust_events,
                adjustNetQuantity=adjust_net,
                recallLossValue=round(recall_loss_value, 2),
            ),
        )

    async def get_procurement_analytics(
        self,
        headers: dict[str, str] | None = None,
        *,
        days: int = 30,
        from_date: str | None = None,
        to_date: str | None = None,
        now: datetime | None = None,
    ) -> ProcurementAnalyticsResponse:
        tz = self._settings.tzinfo
        start_date, end_date, _ = self._resolve_date_range(
            days=days, from_date=from_date, to_date=to_date, now=now
        )

        receipts, suppliers = await asyncio.gather(
            self._core.get_import_receipts(headers),
            self._core.get_suppliers(headers),
        )

        supplier_name_by_id = {
            _to_int(sup.get("id")): str(sup.get("name") or f"NCC #{sup.get('id')}")
            for sup in suppliers
        }

        total_import_value = 0.0
        confirmed_receipts = 0
        pending_receipts = 0
        sup_agg: dict[int, dict[str, Any]] = {}

        # Chronological history across all CONFIRMED receipts for price change detection
        price_history: dict[int, list[tuple[datetime, float, str]]] = {}

        for rec in receipts:
            status = str(rec.get("status") or "").upper()
            created = _parse_datetime(rec.get("createdAt"), tz)
            rec_date = created.date() if created is not None else None
            in_period = rec_date is not None and start_date <= rec_date <= end_date

            if in_period:
                if status == "CONFIRMED":
                    confirmed_receipts += 1
                    amount = _to_float(rec.get("totalAmount"))
                    total_import_value += amount
                    sid = _to_int(rec.get("supplierId"))
                    sname = str(rec.get("supplierName") or "").strip() or supplier_name_by_id.get(
                        sid, f"NCC #{sid}"
                    )
                    if sid not in sup_agg:
                        sup_agg[sid] = {
                            "supplierName": sname,
                            "receiptCount": 0,
                            "totalAmount": 0.0,
                        }
                    sup_agg[sid]["receiptCount"] += 1
                    sup_agg[sid]["totalAmount"] += amount
                elif status == "PENDING":
                    pending_receipts += 1

            if status == "CONFIRMED" and created is not None:
                for det in rec.get("details") or []:
                    mid = _to_int(det.get("medicineId"))
                    imp_price = _to_float(det.get("importPrice"))
                    if mid <= 0 or imp_price <= 0:
                        continue
                    mname = str(det.get("medicineName") or "").strip() or f"Thuốc #{mid}"
                    price_history.setdefault(mid, []).append((created, imp_price, mname))

        supplier_breakdown = [
            SupplierBreakdownItem(
                supplierId=sid,
                supplierName=v["supplierName"],
                receiptCount=v["receiptCount"],
                totalAmount=round(v["totalAmount"], 2),
                sharePct=round((v["totalAmount"] / total_import_value) * 100, 1)
                if total_import_value > 0
                else 0.0,
            )
            for sid, v in sorted(
                sup_agg.items(), key=lambda kv: kv[1]["totalAmount"], reverse=True
            )
        ]

        price_changes: list[ImportPriceChangeItem] = []
        for mid, history in price_history.items():
            if len(history) < 2:
                continue
            history.sort(key=lambda item: item[0])
            prev_price = history[-2][1]
            latest_dt, latest_price, mname = history[-1]
            if prev_price <= 0 or latest_price == prev_price:
                continue
            change_pct = round(((latest_price - prev_price) / prev_price) * 100, 1)
            price_changes.append(
                ImportPriceChangeItem(
                    medicineId=mid,
                    medicineName=mname,
                    previousPrice=round(prev_price, 2),
                    latestPrice=round(latest_price, 2),
                    changePct=change_pct,
                    latestDate=latest_dt.date().isoformat(),
                )
            )
        price_changes.sort(key=lambda x: abs(x.changePct), reverse=True)

        return ProcurementAnalyticsResponse(
            fromDate=start_date.isoformat(),
            toDate=end_date.isoformat(),
            totalImportValue=round(total_import_value, 2),
            confirmedReceipts=confirmed_receipts,
            pendingReceipts=pending_receipts,
            supplierBreakdown=supplier_breakdown,
            priceChanges=price_changes[:20],
        )

    async def get_loyalty_analytics(
        self,
        headers: dict[str, str] | None = None,
    ) -> LoyaltyAnalyticsResponse:
        customers = await self._sales.list_customers_all(headers)
        total_customers = len(customers)
        zalo_linked_count = sum(1 for c in customers if c.get("zaloLinked"))
        total_active_points = sum(_to_int(c.get("totalPoints")) for c in customers)
        zalo_rate = (
            round((zalo_linked_count / total_customers) * 100, 1)
            if total_customers > 0
            else 0.0
        )

        ranked = sorted(
            customers, key=lambda c: _to_int(c.get("totalPoints")), reverse=True
        )[:10]

        return LoyaltyAnalyticsResponse(
            totalCustomers=total_customers,
            zaloLinkedCount=zalo_linked_count,
            zaloLinkedRatePct=zalo_rate,
            totalActivePoints=total_active_points,
            topCustomers=[
                LoyaltyTopCustomerItem(
                    id=str(c.get("id") or ""),
                    phone=str(c.get("phone") or ""),
                    fullName=c.get("fullName"),
                    zaloLinked=bool(c.get("zaloLinked")),
                    totalPoints=_to_int(c.get("totalPoints")),
                )
                for c in ranked
            ],
        )

    async def get_profit_analytics(
        self,
        headers: dict[str, str] | None = None,
        *,
        days: int = 30,
        from_date: str | None = None,
        to_date: str | None = None,
        completed_only: bool = True,
        expiring_days: int = 90,
        now: datetime | None = None,
    ) -> ProfitAnalyticsResponse:
        tz = self._settings.tzinfo
        start_date, end_date, period_days = self._resolve_date_range(
            days=days, from_date=from_date, to_date=to_date, now=now
        )
        prev_end = start_date - timedelta(days=1)
        prev_start = prev_end - timedelta(days=period_days - 1)
        window_dates: list[date] = [
            start_date + timedelta(days=offset) for offset in range(period_days)
        ]

        current_sales, prev_sales, stocks, expiring, imports, recall_movements = await asyncio.gather(
            self._sales.list_sales_all(
                headers,
                from_date=start_date.isoformat(),
                to_date=end_date.isoformat(),
                max_pages=self._settings.max_sales_pages,
            ),
            self._sales.list_sales_all(
                headers,
                from_date=prev_start.isoformat(),
                to_date=prev_end.isoformat(),
                max_pages=self._settings.max_sales_pages,
            ),
            self._core.get_stocks(headers),
            self._core.get_expiring_alerts(headers, days=expiring_days),
            self._core.get_import_receipts(headers, status="CONFIRMED"),
            self._core.get_stock_movements(
                headers,
                movement_type="RECALL",
                from_date=start_date.isoformat(),
                to_date=end_date.isoformat(),
            ),
        )

        category_by_med: dict[int, str] = {}
        for st in stocks:
            mid = _to_int(st.get("medicineId"))
            if mid > 0:
                category_by_med[mid] = (
                    str(st.get("categoryName") or "").strip() or "Chưa phân loại"
                )

        # Fallback unit cost per medicine from latest CONFIRMED import receipt
        fallback_cost_by_med: dict[int, float] = {}
        fallback_ts_by_med: dict[int, datetime] = {}
        import_by_day: dict[date, float] = {d: 0.0 for d in window_dates}
        total_import_spend = 0.0

        for receipt in imports:
            if str(receipt.get("status") or "").upper() != "CONFIRMED":
                continue
            created = _parse_datetime(receipt.get("createdAt"), tz)
            if created is not None:
                rec_date = created.date()
                if start_date <= rec_date <= end_date:
                    amt = _to_float(receipt.get("totalAmount"))
                    total_import_spend += amt
                    if rec_date in import_by_day:
                        import_by_day[rec_date] += amt

            sort_dt = created or datetime.min.replace(tzinfo=tz)
            for det in receipt.get("details") or []:
                mid = _to_int(det.get("medicineId"))
                imp_price = _to_float(det.get("importPrice"))
                if mid <= 0 or imp_price <= 0:
                    continue
                if mid not in fallback_ts_by_med or sort_dt >= fallback_ts_by_med[mid]:
                    fallback_ts_by_med[mid] = sort_dt
                    fallback_cost_by_med[mid] = imp_price

        current_counted = [s for s in current_sales if _is_counted_sale(s, completed_only)]
        prev_counted = [s for s in prev_sales if _is_counted_sale(s, completed_only)]

        hydrated_current, hydrated_prev = await asyncio.gather(
            self._hydrate_sales_details(headers, current_counted, tz),
            self._hydrate_sales_details(headers, prev_counted, tz),
        )

        def _compute_sale_line_metrics(
            sale: dict[str, Any],
        ) -> tuple[float, float, int, list[dict[str, Any]]]:
            sale_total = _to_float(sale.get("totalPrice"))
            sale_discount = _to_float(sale.get("discountAmount"))
            sale_subtotal = _to_float(sale.get("subtotal"))
            details = sale.get("details") or []
            if sale_subtotal <= 0:
                sale_subtotal = sum(_to_float(d.get("lineTotal")) for d in details)
            if sale_subtotal <= 0 and sale_total > 0:
                sale_subtotal = sale_total + sale_discount

            sale_net_rev = 0.0
            sale_cogs = 0.0
            est_lines = 0
            line_rows: list[dict[str, Any]] = []

            for det in details:
                mid = _to_int(det.get("medicineId"))
                raw_name = det.get("medicineName")
                mname = (
                    str(raw_name).strip()
                    if raw_name and str(raw_name).strip()
                    else f"Thuốc #{mid}"
                )
                qty_base = _to_int(
                    det.get("quantityBase")
                    if det.get("quantityBase") is not None
                    else det.get("quantity")
                )
                line_total = _to_float(det.get("lineTotal"))

                if sale_subtotal > 0 and details:
                    ratio = line_total / sale_subtotal
                    line_net_rev = sale_total * ratio if sale_total >= 0 else line_total
                else:
                    line_net_rev = line_total

                raw_total_cost = _to_float(det.get("totalCost"))
                raw_unit_cost = _to_float(det.get("unitCost"))
                if raw_total_cost > 0:
                    line_cogs = raw_total_cost
                    eff_unit_cost = (raw_total_cost / qty_base) if qty_base > 0 else raw_unit_cost
                elif raw_unit_cost > 0:
                    line_cogs = raw_unit_cost * qty_base
                    eff_unit_cost = raw_unit_cost
                else:
                    fb_cost = fallback_cost_by_med.get(mid, 0.0)
                    line_cogs = fb_cost * qty_base
                    eff_unit_cost = fb_cost
                    if fb_cost > 0:
                        est_lines += 1

                sale_net_rev += line_net_rev
                sale_cogs += line_cogs
                line_rows.append(
                    {
                        "medicineId": mid,
                        "medicineName": mname,
                        "unitName": det.get("unitName"),
                        "qtyBase": qty_base,
                        "lineNetRev": line_net_rev,
                        "lineCogs": line_cogs,
                        "effUnitCost": eff_unit_cost,
                    }
                )

            if not details:
                sale_net_rev = sale_total

            return sale_net_rev, sale_cogs, est_lines, line_rows

        net_revenue = 0.0
        total_cogs = 0.0
        paid_revenue = 0.0
        estimated_cost_lines_count = 0

        rev_by_day: dict[date, float] = {d: 0.0 for d in window_dates}
        cogs_by_day: dict[date, float] = {d: 0.0 for d in window_dates}
        paid_by_day: dict[date, float] = {d: 0.0 for d in window_dates}

        med_agg: dict[int, dict[str, Any]] = {}
        cat_agg: dict[str, dict[str, Any]] = {}
        below_cost_items: list[BelowCostSaleItem] = []

        # Track paid revenue and ensure net_revenue covers all current_counted sales
        # (even if older sales exceed detail hydration cap, avoiding paidRevenue > netRevenue).
        hydrated_ids = {_to_int(s.get("id")) for s in hydrated_current}
        for sale in current_counted:
            tp = _to_float(sale.get("totalPrice"))
            created = _parse_datetime(sale.get("createdAt"), tz)
            raw_pay_status = sale.get("paymentStatus")
            pay_status = str(raw_pay_status or "").upper()
            sale_status = str(sale.get("status") or "").upper()
            is_paid = (pay_status == "PAID") if raw_pay_status else (sale_status == "COMPLETED")
            if is_paid:
                paid_revenue += tp
                if created is not None and created.date() in paid_by_day:
                    paid_by_day[created.date()] += tp
            if _to_int(sale.get("id")) not in hydrated_ids:
                net_revenue += tp
                if created is not None and created.date() in rev_by_day:
                    rev_by_day[created.date()] += tp

        for sale in hydrated_current:
            sale_net_rev, sale_cogs, est_lines, line_rows = _compute_sale_line_metrics(sale)
            net_revenue += sale_net_rev
            total_cogs += sale_cogs
            estimated_cost_lines_count += est_lines

            created = _parse_datetime(sale.get("createdAt"), tz)
            if created is not None and created.date() in rev_by_day:
                rev_by_day[created.date()] += sale_net_rev
                cogs_by_day[created.date()] += sale_cogs

            sale_id = _to_int(sale.get("id"))
            created_str = sale.get("createdAt")
            for row in line_rows:
                mid = row["medicineId"]
                mname = row["medicineName"]
                qty_base = row["qtyBase"]
                line_net = row["lineNetRev"]
                line_c = row["lineCogs"]
                eff_cost = row["effUnitCost"]

                if mid not in med_agg:
                    med_agg[mid] = {
                        "medicineId": mid,
                        "medicineName": mname,
                        "soldQuantityBase": 0,
                        "revenue": 0.0,
                        "cogs": 0.0,
                    }
                elif med_agg[mid]["medicineName"].startswith("Thuốc #") and not mname.startswith("Thuốc #"):
                    med_agg[mid]["medicineName"] = mname
                med_agg[mid]["soldQuantityBase"] += qty_base
                med_agg[mid]["revenue"] += line_net
                med_agg[mid]["cogs"] += line_c

                cat_name = category_by_med.get(mid, "Chưa phân loại")
                if cat_name not in cat_agg:
                    cat_agg[cat_name] = {"revenue": 0.0, "cogs": 0.0}
                cat_agg[cat_name]["revenue"] += line_net
                cat_agg[cat_name]["cogs"] += line_c

                if eff_cost > 0 and qty_base > 0:
                    eff_price = line_net / qty_base
                    if eff_price < eff_cost - 0.005:
                        below_cost_items.append(
                            BelowCostSaleItem(
                                saleId=sale_id,
                                medicineId=mid,
                                medicineName=mname,
                                unitName=row["unitName"],
                                effectiveUnitPrice=round(eff_price, 2),
                                unitCost=round(eff_cost, 2),
                                quantityBase=qty_base,
                                lossAmount=round((eff_cost - eff_price) * qty_base, 2),
                                createdAt=str(created_str) if created_str is not None else None,
                            )
                        )

        prev_net_revenue = 0.0
        prev_cogs = 0.0
        for sale in hydrated_prev:
            p_rev, p_cogs, _, _ = _compute_sale_line_metrics(sale)
            prev_net_revenue += p_rev
            prev_cogs += p_cogs

        gross_profit = net_revenue - total_cogs
        gross_margin_pct = (
            round((gross_profit / net_revenue) * 100, 1) if net_revenue > 0 else 0.0
        )
        previous_gross_profit = prev_net_revenue - prev_cogs
        gross_profit_growth_pct: float | None = None
        if previous_gross_profit != 0:
            gross_profit_growth_pct = round(
                ((gross_profit - previous_gross_profit) / abs(previous_gross_profit)) * 100,
                1,
            )

        # Inventory valuation
        inventory_value = sum(_to_float(st.get("inventoryValue")) for st in stocks)
        available_inventory_value = sum(
            _to_float(st.get("availableInventoryValue")) for st in stocks
        )
        expired_inventory_value = sum(
            _to_float(st.get("expiredInventoryValue")) for st in stocks
        )
        expiring_inventory_value = 0.0
        expired_batch_fallback_value = 0.0
        for batch in expiring:
            days_left = _to_int(batch.get("daysUntilExpiry"))
            alert_level = str(batch.get("alertLevel") or "").upper()
            b_val = _to_float(batch.get("stockValue"))
            if b_val <= 0:
                mid = _to_int(batch.get("medicineId"))
                b_cost = _to_float(batch.get("unitCost")) or fallback_cost_by_med.get(mid, 0.0)
                b_val = _to_float(batch.get("quantity")) * b_cost
            if alert_level == "EXPIRED" or days_left <= 0:
                expired_batch_fallback_value += b_val
            else:
                expiring_inventory_value += b_val

        if expired_inventory_value <= 0 and expired_batch_fallback_value > 0:
            expired_inventory_value = expired_batch_fallback_value

        # Recall loss
        recall_loss_value = 0.0
        for mv in recall_movements:
            if str(mv.get("movementType") or "").upper() != "RECALL":
                continue
            loss_val = _to_float(mv.get("totalCostValue"))
            if loss_val <= 0:
                mid = _to_int(mv.get("medicineId"))
                u_cost = _to_float(mv.get("unitCost")) or fallback_cost_by_med.get(mid, 0.0)
                loss_val = abs(_to_int(mv.get("quantityChange"))) * u_cost
            recall_loss_value += loss_val

        profit_after_recall_loss = gross_profit - recall_loss_value
        net_cash_flow = paid_revenue - total_import_spend

        daily_series = [
            ProfitSeriesPointResponse(
                label=f"{d.day}/{d.month}",
                revenue=round(rev_by_day[d], 2),
                cogs=round(cogs_by_day[d], 2),
                grossProfit=round(rev_by_day[d] - cogs_by_day[d], 2),
                importCost=round(import_by_day[d], 2),
                netCashFlow=round(paid_by_day[d] - import_by_day[d], 2),
            )
            for d in window_dates
        ]

        med_items = [
            MedicineProfitItem(
                medicineId=v["medicineId"],
                medicineName=v["medicineName"],
                soldQuantityBase=v["soldQuantityBase"],
                revenue=round(v["revenue"], 2),
                cogs=round(v["cogs"], 2),
                grossProfit=round(v["revenue"] - v["cogs"], 2),
                grossMarginPct=round(((v["revenue"] - v["cogs"]) / v["revenue"]) * 100, 1)
                if v["revenue"] > 0
                else 0.0,
            )
            for v in med_agg.values()
        ]
        top_profit_medicines = sorted(
            med_items, key=lambda x: x.grossProfit, reverse=True
        )[:10]
        top_margin_medicines = sorted(
            [m for m in med_items if m.revenue > 0],
            key=lambda x: x.grossMarginPct,
            reverse=True,
        )[:10]

        category_profit = [
            CategoryProfitItem(
                categoryName=cname,
                revenue=round(v["revenue"], 2),
                cogs=round(v["cogs"], 2),
                grossProfit=round(v["revenue"] - v["cogs"], 2),
                grossMarginPct=round(((v["revenue"] - v["cogs"]) / v["revenue"]) * 100, 1)
                if v["revenue"] > 0
                else 0.0,
            )
            for cname, v in sorted(
                cat_agg.items(),
                key=lambda kv: (kv[1]["revenue"] - kv[1]["cogs"]),
                reverse=True,
            )
        ]

        below_cost_items.sort(key=lambda x: x.lossAmount, reverse=True)

        return ProfitAnalyticsResponse(
            fromDate=start_date.isoformat(),
            toDate=end_date.isoformat(),
            periodDays=period_days,
            netRevenue=round(net_revenue, 2),
            cogs=round(total_cogs, 2),
            grossProfit=round(gross_profit, 2),
            grossMarginPct=gross_margin_pct,
            previousGrossProfit=round(previous_gross_profit, 2),
            grossProfitGrowthPct=gross_profit_growth_pct,
            inventoryValue=round(inventory_value, 2),
            availableInventoryValue=round(available_inventory_value, 2),
            expiringInventoryValue=round(expiring_inventory_value, 2),
            expiredInventoryValue=round(expired_inventory_value, 2),
            recallLossValue=round(recall_loss_value, 2),
            profitAfterRecallLoss=round(profit_after_recall_loss, 2),
            paidRevenue=round(paid_revenue, 2),
            totalImportSpend=round(total_import_spend, 2),
            netCashFlow=round(net_cash_flow, 2),
            estimatedCostLinesCount=estimated_cost_lines_count,
            isTruncated=len(current_counted) > len(hydrated_current),
            dailySeries=daily_series,
            topProfitMedicines=top_profit_medicines,
            topMarginMedicines=top_margin_medicines,
            categoryProfit=category_profit,
            belowCostItems=below_cost_items[:20],
        )
