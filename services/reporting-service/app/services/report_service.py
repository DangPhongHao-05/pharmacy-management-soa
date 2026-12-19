import asyncio
from datetime import date, datetime, timedelta
from typing import Any
from zoneinfo import ZoneInfo

from app.clients.core_client import CoreClient
from app.clients.sales_client import SalesClient
from app.config import Settings
from app.schemas.report import (
    InventoryReportResponse,
    ReportSummaryResponse,
    RevenuePointResponse,
    TopMedicineResponse,
)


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
    if status == "CANCELLED":
        return False
    if completed_only and status != "COMPLETED":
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
        completed_only: bool = False,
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
        completed_only: bool = False,
        now: datetime | None = None,
    ) -> list[RevenuePointResponse]:
        tz = self._settings.tzinfo
        current = self._current_time(now)
        today = current.date()
        start_date = today - timedelta(days=days - 1)
        window_dates: list[date] = [
            start_date + timedelta(days=offset) for offset in range(days)
        ]

        sales, imports = await asyncio.gather(
            self._sales.list_sales_all(
                headers,
                from_date=start_date.isoformat(),
                to_date=today.isoformat(),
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
        completed_only: bool = False,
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
