from datetime import datetime
from typing import Any
from zoneinfo import ZoneInfo

import httpx
import pytest

from app.clients.base import UpstreamServiceError, extract_forward_headers
from app.clients.core_client import CoreClient
from app.clients.sales_client import SalesClient
from app.config import Settings
from app.main import create_app
from app.routers.reports import get_report_service
from app.services.report_service import ReportService

VN_TZ = ZoneInfo("Asia/Ho_Chi_Minh")
FIXED_NOW = datetime(2026, 12, 19, 9, 0, 0, tzinfo=VN_TZ)


class FakeCoreClient:
    def __init__(
        self,
        *,
        stocks: list[dict[str, Any]] | None = None,
        expiring: list[dict[str, Any]] | None = None,
        low_stock: list[dict[str, Any]] | None = None,
        imports: list[dict[str, Any]] | None = None,
        suppliers: list[dict[str, Any]] | None = None,
        movements: list[dict[str, Any]] | None = None,
        error: UpstreamServiceError | None = None,
    ) -> None:
        self.stocks = stocks if stocks is not None else []
        self.expiring = expiring if expiring is not None else []
        self.low_stock = low_stock if low_stock is not None else []
        self.imports = imports if imports is not None else []
        self.suppliers = suppliers if suppliers is not None else []
        self.movements = movements if movements is not None else []
        self.error = error
        self.last_headers: dict[str, str] | None = None

    async def get_stocks(self, headers: dict[str, str] | None = None) -> list[dict[str, Any]]:
        self.last_headers = headers
        if self.error:
            raise self.error
        return self.stocks

    async def get_expiring_alerts(
        self,
        headers: dict[str, str] | None = None,
        days: int = 90,
    ) -> list[dict[str, Any]]:
        self.last_headers = headers
        if self.error:
            raise self.error
        return self.expiring

    async def get_low_stock_alerts(
        self,
        headers: dict[str, str] | None = None,
        threshold: int = 50,
    ) -> list[dict[str, Any]]:
        self.last_headers = headers
        if self.error:
            raise self.error
        return self.low_stock

    async def get_import_receipts(
        self,
        headers: dict[str, str] | None = None,
        status: str | None = None,
    ) -> list[dict[str, Any]]:
        self.last_headers = headers
        if self.error:
            raise self.error
        if status:
            return [r for r in self.imports if str(r.get("status", "")).upper() == status.upper()]
        return self.imports

    async def get_suppliers(self, headers: dict[str, str] | None = None) -> list[dict[str, Any]]:
        self.last_headers = headers
        if self.error:
            raise self.error
        return self.suppliers

    async def get_stock_movements(
        self,
        headers: dict[str, str] | None = None,
        *,
        movement_type: str | None = None,
        from_date: str | None = None,
        to_date: str | None = None,
    ) -> list[dict[str, Any]]:
        self.last_headers = headers
        if self.error:
            raise self.error
        if movement_type:
            return [
                m for m in self.movements
                if str(m.get("movementType", "")).upper() == movement_type.upper()
            ]
        return self.movements


class FakeSalesClient:
    def __init__(
        self,
        *,
        sales: list[dict[str, Any]] | None = None,
        details_by_id: dict[int, dict[str, Any]] | None = None,
        customers: list[dict[str, Any]] | None = None,
        error: UpstreamServiceError | None = None,
    ) -> None:
        self.sales = sales if sales is not None else []
        self.details_by_id = details_by_id if details_by_id is not None else {}
        self.customers = customers if customers is not None else []
        self.error = error
        self.last_headers: dict[str, str] | None = None
        self.requested_detail_ids: list[int] = []

    async def list_sales_all(
        self,
        headers: dict[str, str] | None = None,
        from_date: str | None = None,
        to_date: str | None = None,
        status: str | None = None,
        max_pages: int = 20,
    ) -> list[dict[str, Any]]:
        self.last_headers = headers
        if self.error:
            raise self.error
        return self.sales

    async def get_sales_details_batch(
        self,
        headers: dict[str, str] | None,
        sale_ids: list[int],
        concurrency: int = 10,
    ) -> list[dict[str, Any]]:
        self.last_headers = headers
        self.requested_detail_ids = list(sale_ids)
        if self.error:
            raise self.error
        return [self.details_by_id[sid] for sid in sale_ids if sid in self.details_by_id]

    async def list_customers_all(
        self,
        headers: dict[str, str] | None = None,
        max_pages: int = 20,
    ) -> list[dict[str, Any]]:
        self.last_headers = headers
        if self.error:
            raise self.error
        return self.customers


def _make_settings(**overrides: Any) -> Settings:
    base: dict[str, Any] = {
        "SOA_PHARMACY_MANAGEMENT_REPORT_CORE_SERVICE_URL": "http://core.test",
        "SOA_PHARMACY_MANAGEMENT_REPORT_SALES_SERVICE_URL": "http://sales.test",
        "REPORT_TIMEZONE": "Asia/Ho_Chi_Minh",
        "REPORT_ALLOW_DEV_USER_FALLBACK": True,
        "REPORT_DEV_USER_ID": "1",
    }
    base.update(overrides)
    return Settings(**base)


@pytest.mark.asyncio
async def test_health_endpoints() -> None:
    app = create_app(_make_settings())
    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        for path in ("/health", "/api/report/health"):
            res = await client.get(path)
            assert res.status_code == 200
            assert res.json() == {"status": "ok", "service": "reporting-service"}


@pytest.mark.asyncio
async def test_summary_excludes_cancelled_supports_completed_only_and_timezone() -> None:
    settings = _make_settings()
    core = FakeCoreClient(
        stocks=[{"id": 1}, {"id": 2}, {"id": 3}],
        expiring=[{"batchId": 10}],
        low_stock=[{"medicineId": 2}, {"medicineId": 3}],
    )
    sales = FakeSalesClient(
        sales=[
            # 2026-12-18T18:00:00Z == 2026-12-19 01:00:00+07:00 (today in VN)
            {
                "id": 1,
                "status": "COMPLETED",
                "totalPrice": 120000,
                "createdAt": "2026-12-18T18:00:00Z",
            },
            # Today, PENDING
            {
                "id": 2,
                "status": "PENDING",
                "totalPrice": 50000,
                "createdAt": "2026-12-19T08:00:00+07:00",
            },
            # Today, CANCELLED (excluded)
            {
                "id": 3,
                "status": "CANCELLED",
                "totalPrice": 999999,
                "createdAt": "2026-12-19T08:30:00+07:00",
            },
            # Same month, earlier day
            {
                "id": 4,
                "status": "COMPLETED",
                "totalPrice": 200000,
                "createdAt": "2026-12-10T10:00:00+07:00",
            },
            # Previous month (excluded)
            {
                "id": 5,
                "status": "COMPLETED",
                "totalPrice": 500000,
                "createdAt": "2026-11-30T23:00:00+07:00",
            },
        ]
    )
    service = ReportService(core, sales, settings)

    summary_all = await service.get_summary(completed_only=False, now=FIXED_NOW)
    assert summary_all.todayRevenue == 170000.0
    assert summary_all.monthRevenue == 370000.0
    assert summary_all.todayOrders == 2
    assert summary_all.totalMedicines == 3
    assert summary_all.expiringSoonCount == 1
    assert summary_all.lowStockCount == 2

    # Mặc định completed_only=True
    summary_completed = await service.get_summary(now=FIXED_NOW)
    assert summary_completed.todayRevenue == 120000.0
    assert summary_completed.monthRevenue == 320000.0
    assert summary_completed.todayOrders == 1


@pytest.mark.asyncio
async def test_revenue_series_buckets_and_ignores_draft_imports() -> None:
    settings = _make_settings()
    core = FakeCoreClient(
        imports=[
            {
                "id": 1,
                "status": "CONFIRMED",
                "totalAmount": 500000,
                "createdAt": "2026-12-19T07:00:00+07:00",
            },
            {
                "id": 2,
                "status": "DRAFT",
                "totalAmount": 999999,
                "createdAt": "2026-12-19T07:30:00+07:00",
            },
            {
                "id": 3,
                "status": "CONFIRMED",
                "totalAmount": 300000,
                "createdAt": "2026-12-15T12:00:00+07:00",
            },
        ]
    )
    sales = FakeSalesClient(
        sales=[
            {
                "id": 1,
                "status": "COMPLETED",
                "totalPrice": 150000,
                "createdAt": "2026-12-19T08:15:00+07:00",
            },
            {
                "id": 2,
                "status": "CANCELLED",
                "totalPrice": 400000,
                "createdAt": "2026-12-19T08:20:00+07:00",
            },
            {
                "id": 3,
                "status": "COMPLETED",
                "totalPrice": 80000,
                "createdAt": "2026-12-13T10:00:00+07:00",
            },
        ]
    )
    service = ReportService(core, sales, settings)

    points = await service.get_revenue_series(days=7, now=FIXED_NOW)
    assert len(points) == 7
    assert [p.label for p in points] == [
        "13/12",
        "14/12",
        "15/12",
        "16/12",
        "17/12",
        "18/12",
        "19/12",
    ]
    assert points[0].revenue == 80000.0
    assert points[0].importCost == 0.0
    assert points[2].importCost == 300000.0
    assert points[-1].revenue == 150000.0
    assert points[-1].importCost == 500000.0


@pytest.mark.asyncio
async def test_top_medicines_fetches_details_aggregates_and_sorts() -> None:
    settings = _make_settings()
    core = FakeCoreClient()
    sales = FakeSalesClient(
        sales=[
            {"id": 101, "status": "COMPLETED", "createdAt": "2026-12-19T08:00:00+07:00"},
            {"id": 102, "status": "COMPLETED", "createdAt": "2026-12-18T14:00:00+07:00"},
            {"id": 103, "status": "CANCELLED", "createdAt": "2026-12-18T15:00:00+07:00"},
        ],
        details_by_id={
            101: {
                "id": 101,
                "details": [
                    {
                        "medicineId": 1,
                        "medicineName": "Paracetamol 500mg",
                        "quantityBase": 20,
                        "lineTotal": 60000,
                    },
                    {
                        "medicineId": 2,
                        "medicineName": None,
                        "quantityBase": 5,
                        "lineTotal": 250000,
                    },
                ],
            },
            102: {
                "id": 102,
                "details": [
                    {
                        "medicineId": 1,
                        "medicineName": "Paracetamol 500mg",
                        "quantityBase": 30,
                        "lineTotal": 90000,
                    },
                    {
                        "medicineId": 3,
                        "medicineName": "Vitamin C",
                        "quantityBase": 10,
                        "lineTotal": 50000,
                    },
                ],
            },
        },
    )
    service = ReportService(core, sales, settings)

    top = await service.get_top_medicines(limit=2, days=30, now=FIXED_NOW)
    assert sales.requested_detail_ids == [101, 102]
    assert len(top) == 2
    assert top[0].medicineName == "Thuốc #2"
    assert top[0].soldQuantity == 5
    assert top[0].revenue == 250000.0
    assert top[1].medicineName == "Paracetamol 500mg"
    assert top[1].soldQuantity == 50
    assert top[1].revenue == 150000.0


@pytest.mark.asyncio
async def test_sales_client_paginates_all_pages() -> None:
    calls: list[dict[str, str]] = []

    def handler(request: httpx.Request) -> httpx.Response:
        calls.append(dict(request.url.params))
        offset = int(request.url.params["offset"])
        if offset == 0:
            items = [{"id": i} for i in range(1, 101)]
        else:
            items = [{"id": i} for i in range(101, 136)]
        return httpx.Response(200, json={"items": items, "total": 135})

    transport = httpx.MockTransport(handler)
    async with httpx.AsyncClient(transport=transport) as http_client:
        client = SalesClient(http_client, "http://sales.test")
        result = await client.list_sales_all(
            headers={"Authorization": "Bearer test-token"},
            from_date="2026-12-01",
            to_date="2026-12-19",
        )

    assert len(result) == 135
    assert len(calls) == 2
    assert calls[0]["offset"] == "0"
    assert calls[0]["limit"] == "100"
    assert calls[1]["offset"] == "100"
    assert calls[1]["fromDate"] == "2026-12-01"
    assert calls[1]["toDate"] == "2026-12-19"


def test_extract_forward_headers_and_dev_fallback() -> None:
    settings_with_fallback = _make_settings(
        REPORT_ALLOW_DEV_USER_FALLBACK=True,
        REPORT_DEV_USER_ID="42",
    )
    forwarded = extract_forward_headers(
        {
            "authorization": "Bearer abc",
            "x-user-id": "7",
            "x-username": "admin",
            "x-role": "ADMIN",
            "x-user-role": "MANAGER",
            "x-ignored": "nope",
        },
        settings_with_fallback,
    )
    assert forwarded == {
        "Authorization": "Bearer abc",
        "X-User-Id": "7",
        "X-Username": "admin",
        "X-Role": "ADMIN",
        "X-User-Role": "MANAGER",
    }

    fallback_only = extract_forward_headers({}, settings_with_fallback)
    assert fallback_only == {"X-User-Id": "42"}

    settings_no_fallback = _make_settings(REPORT_ALLOW_DEV_USER_FALLBACK=False)
    assert extract_forward_headers({}, settings_no_fallback) == {}


@pytest.mark.asyncio
async def test_api_forwards_headers_and_returns_502_on_upstream_error() -> None:
    settings = _make_settings()
    core = FakeCoreClient(
        error=UpstreamServiceError(
            service_name="core-service",
            status_code=502,
            detail="core-service returned HTTP 500",
        )
    )
    sales = FakeSalesClient()
    app = create_app(settings)
    app.dependency_overrides[get_report_service] = lambda: ReportService(core, sales, settings)

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        res = await client.get(
            "/api/report/summary",
            headers={"Authorization": "Bearer xyz", "X-User-Id": "9"},
        )

    assert res.status_code == 502
    assert res.json() == {
        "detail": "core-service returned HTTP 500",
        "upstream": "core-service",
    }
    assert core.last_headers == {"Authorization": "Bearer xyz", "X-User-Id": "9"}


@pytest.mark.asyncio
async def test_inventory_report_endpoint() -> None:
    settings = _make_settings()
    core = FakeCoreClient(
        stocks=[{"medicineId": 1}, {"medicineId": 2}],
        expiring=[{"batchId": 11, "batchNumber": "B01"}],
        low_stock=[{"medicineId": 2, "totalQuantity": 10}],
    )
    sales = FakeSalesClient()
    app = create_app(settings)
    app.dependency_overrides[get_report_service] = lambda: ReportService(core, sales, settings)

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        res = await client.get("/api/report/inventory?expiringDays=60&lowStockThreshold=20")

    assert res.status_code == 200
    assert res.json() == {
        "totalMedicines": 2,
        "expiringSoonCount": 1,
        "lowStockCount": 1,
        "expiringBatches": [{"batchId": 11, "batchNumber": "B01"}],
        "lowStockItems": [{"medicineId": 2, "totalQuantity": 10}],
    }


@pytest.mark.asyncio
async def test_core_client_raises_upstream_error_on_timeout() -> None:
    def handler(_request: httpx.Request) -> httpx.Response:
        raise httpx.ReadTimeout("timeout")

    transport = httpx.MockTransport(handler)
    async with httpx.AsyncClient(transport=transport) as http_client:
        client = CoreClient(http_client, "http://core.test")
        with pytest.raises(UpstreamServiceError) as exc_info:
            await client.get_stocks()

    assert exc_info.value.status_code == 504
    assert exc_info.value.service_name == "core-service"


@pytest.mark.asyncio
async def test_reports_require_manager_role() -> None:
    settings = _make_settings(REPORT_ALLOW_DEV_USER_FALLBACK=False)
    core = FakeCoreClient(stocks=[{"medicineId": 1}], expiring=[], low_stock=[])
    sales = FakeSalesClient()
    app = create_app(settings)
    app.dependency_overrides[get_report_service] = lambda: ReportService(core, sales, settings)

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        staff_res = await client.get(
            "/api/report/inventory",
            headers={"X-User-Role": "STAFF"},
        )
        assert staff_res.status_code == 403

        no_role_res = await client.get("/api/report/inventory")
        assert no_role_res.status_code == 403

        manager_res = await client.get(
            "/api/report/inventory",
            headers={"X-User-Role": "ROLE_MANAGER"},
        )
        assert manager_res.status_code == 200


@pytest.mark.asyncio
async def test_sales_analytics_breakdowns_and_staff_anomalies() -> None:
    settings = _make_settings()
    core = FakeCoreClient(
        stocks=[
            {"medicineId": 1, "categoryName": "Giảm đau"},
            {"medicineId": 2, "categoryName": "Kháng sinh"},
        ]
    )
    sales = FakeSalesClient(
        sales=[
            {
                "id": 1,
                "status": "COMPLETED",
                "paymentStatus": "PAID",
                "subtotal": 200000,
                "discountAmount": 20000,
                "totalPrice": 180000,
                "creatorUserId": 7,
                "creatorUsername": "duocsi_a",
                "customerPhone": "0901234567",
                "createdAt": "2026-12-19T08:15:00+07:00",
                "details": [
                    {"medicineId": 1, "medicineName": "Paracetamol", "quantityBase": 20, "lineTotal": 200000}
                ],
                "payments": [
                    {"method": "PAYOS", "paymentStatus": "PAID", "amount": 180000}
                ],
            },
            {
                "id": 2,
                "status": "CANCELLED",
                "paymentStatus": "PENDING",
                "subtotal": 50000,
                "discountAmount": 0,
                "totalPrice": 50000,
                "creatorUserId": 7,
                "createdAt": "2026-12-19T09:00:00+07:00",
            },
            {
                "id": 3,
                "status": "CANCELLED",
                "paymentStatus": "PENDING",
                "subtotal": 50000,
                "discountAmount": 0,
                "totalPrice": 50000,
                "creatorUserId": 7,
                "createdAt": "2026-12-19T09:10:00+07:00",
            },
            {
                "id": 4,
                "status": "CANCELLED",
                "paymentStatus": "PENDING",
                "subtotal": 50000,
                "discountAmount": 0,
                "totalPrice": 50000,
                "creatorUserId": 7,
                "createdAt": "2026-12-19T09:20:00+07:00",
            },
        ]
    )
    service = ReportService(core, sales, settings)
    res = await service.get_sales_analytics(
        from_date="2026-12-19",
        to_date="2026-12-19",
        now=FIXED_NOW,
    )
    assert res.grossRevenue == 200000.0
    assert res.totalDiscount == 20000.0
    assert res.netRevenue == 180000.0
    assert res.completedOrders == 1
    assert res.cancelledOrders == 3
    assert res.loyaltyOrdersCount == 1
    assert res.loyaltyOrderRatePct == 100.0
    assert res.hourlyDistribution[8].orders == 1
    assert res.paymentBreakdown[0].method == "PAYOS"
    assert res.categoryBreakdown[0].categoryName == "Giảm đau"
    assert res.staffPerformance[0].username == "duocsi_a"
    assert res.staffPerformance[0].isAnomaly is True
    assert "Hủy 3 đơn" in res.staffPerformance[0].anomalyReasons


@pytest.mark.asyncio
async def test_inventory_procurement_and_loyalty_analytics() -> None:
    settings = _make_settings()
    core = FakeCoreClient(
        stocks=[
            {"medicineId": 1, "medicineName": "Paracetamol", "baseUnit": "Viên", "status": "ACTIVE", "availableQuantity": 100},
            {"medicineId": 2, "medicineName": "SlowMed", "baseUnit": "Hộp", "status": "ACTIVE", "availableQuantity": 40},
            {"medicineId": 3, "medicineName": "OutMed", "baseUnit": "Vỉ", "status": "ACTIVE", "availableQuantity": 0},
        ],
        expiring=[
            {"batchId": 1, "daysUntilExpiry": -2, "alertLevel": "EXPIRED"},
            {"batchId": 2, "daysUntilExpiry": 15, "alertLevel": "CRITICAL"},
            {"batchId": 3, "daysUntilExpiry": 45, "alertLevel": "WARN"},
            {"batchId": 4, "daysUntilExpiry": 75, "alertLevel": "INFO"},
        ],
        low_stock=[{"medicineId": 3}],
        movements=[
            {"movementType": "RECALL", "quantityChange": -10},
            {"movementType": "ADJUST", "quantityChange": 5},
        ],
        suppliers=[{"id": 10, "name": "NCC Dược A"}],
        imports=[
            {
                "id": 1,
                "supplierId": 10,
                "status": "CONFIRMED",
                "totalAmount": 100000,
                "createdAt": "2026-12-01T10:00:00+07:00",
                "details": [{"medicineId": 1, "medicineName": "Paracetamol", "importPrice": 1000}],
            },
            {
                "id": 2,
                "supplierId": 10,
                "status": "CONFIRMED",
                "totalAmount": 120000,
                "createdAt": "2026-12-18T10:00:00+07:00",
                "details": [{"medicineId": 1, "medicineName": "Paracetamol", "importPrice": 1200}],
            },
        ],
    )
    sales = FakeSalesClient(
        sales=[
            {
                "id": 1,
                "status": "COMPLETED",
                "createdAt": "2026-12-18T10:00:00+07:00",
                "details": [{"medicineId": 1, "quantityBase": 300}],
            }
        ],
        customers=[
            {"id": "c1", "phone": "0901234567", "fullName": "A", "zaloLinked": True, "totalPoints": 50},
            {"id": "c2", "phone": "0907654321", "fullName": "B", "zaloLinked": False, "totalPoints": 20},
        ],
    )
    service = ReportService(core, sales, settings)

    inv = await service.get_inventory_analytics(sales_window_days=30, now=FIXED_NOW)
    assert inv.outOfStockCount == 1
    assert inv.expiryBuckets.expired == 1
    assert inv.expiryBuckets.days1To30 == 1
    assert inv.expiryBuckets.days31To60 == 1
    assert inv.expiryBuckets.days61To90 == 1
    assert inv.reorderSuggestions[0].medicineId == 1
    assert inv.reorderSuggestions[0].daysOfStockLeft == 10.0
    assert inv.slowMovingMedicines[0].medicineId == 2
    assert inv.movementSummary.recallEvents == 1
    assert inv.movementSummary.recallQuantity == 10
    assert inv.movementSummary.adjustNetQuantity == 5

    proc = await service.get_procurement_analytics(
        from_date="2026-12-01", to_date="2026-12-19", now=FIXED_NOW
    )
    assert proc.totalImportValue == 220000.0
    assert proc.confirmedReceipts == 2
    assert proc.supplierBreakdown[0].supplierName == "NCC Dược A"
    assert proc.priceChanges[0].changePct == 20.0

    loy = await service.get_loyalty_analytics()
    assert loy.totalCustomers == 2
    assert loy.zaloLinkedCount == 1
    assert loy.zaloLinkedRatePct == 50.0
    assert loy.totalActivePoints == 70
    assert loy.topCustomers[0].phone == "0901234567"


@pytest.mark.asyncio
async def test_profit_analytics_accounting_scenario() -> None:
    settings = _make_settings()
    core = FakeCoreClient(
        stocks=[
            {
                "medicineId": 1,
                "medicineName": "Thuốc A",
                "categoryName": "Kháng sinh",
                "availableQuantity": 40,
                "inventoryValue": 3_200_000,
                "availableInventoryValue": 3_200_000,
                "expiredInventoryValue": 0,
            }
        ],
        expiring=[
            {
                "batchId": 1,
                "medicineId": 1,
                "quantity": 40,
                "unitCost": 80_000,
                "stockValue": 3_200_000,
                "daysUntilExpiry": 20,
                "alertLevel": "WITHIN_30_DAYS",
            }
        ],
        imports=[
            {
                "id": 1,
                "status": "CONFIRMED",
                "totalAmount": 8_000_000,
                "createdAt": "2026-12-10T09:00:00+07:00",
                "details": [
                    {"medicineId": 1, "medicineName": "Thuốc A", "importPrice": 80_000}
                ],
            }
        ],
        movements=[
            {
                "id": 1,
                "medicineId": 1,
                "movementType": "RECALL",
                "quantityChange": -40,
                "unitCost": 80_000,
                "totalCostValue": 3_200_000,
            }
        ],
    )
    sales = FakeSalesClient(
        sales=[
            {
                "id": 10,
                "status": "COMPLETED",
                "paymentStatus": "PAID",
                "subtotal": 6_000_000,
                "discountAmount": 0,
                "totalPrice": 6_000_000,
                "createdAt": "2026-12-15T10:00:00+07:00",
                "details": [
                    {
                        "medicineId": 1,
                        "medicineName": "Thuốc A",
                        "unitName": "hộp",
                        "quantityBase": 60,
                        "lineTotal": 6_000_000,
                        "unitCost": 80_000,
                        "totalCost": 4_800_000,
                    }
                ],
            }
        ]
    )

    service = ReportService(core, sales, settings)
    res = await service.get_profit_analytics(
        from_date="2026-12-01", to_date="2026-12-19", now=FIXED_NOW
    )

    assert res.netRevenue == 6_000_000.0
    assert res.cogs == 4_800_000.0
    assert res.grossProfit == 1_200_000.0
    assert res.grossMarginPct == 20.0
    assert res.inventoryValue == 3_200_000.0
    assert res.expiringInventoryValue == 3_200_000.0
    assert res.recallLossValue == 3_200_000.0
    assert res.profitAfterRecallLoss == -2_000_000.0
    assert res.paidRevenue == 6_000_000.0
    assert res.totalImportSpend == 8_000_000.0
    assert res.netCashFlow == -2_000_000.0
    assert res.estimatedCostLinesCount == 0
    assert res.belowCostItems == []


@pytest.mark.asyncio
async def test_profit_analytics_below_cost_and_fallback_cost() -> None:
    settings = _make_settings()
    core = FakeCoreClient(
        stocks=[
            {
                "medicineId": 2,
                "medicineName": "Thuốc B",
                "availableQuantity": 10,
                "inventoryValue": 500_000,
                "availableInventoryValue": 500_000,
                "expiredInventoryValue": 0,
            }
        ],
        imports=[
            {
                "id": 2,
                "status": "CONFIRMED",
                "totalAmount": 500_000,
                "createdAt": "2026-12-05T09:00:00+07:00",
                "details": [
                    {"medicineId": 2, "medicineName": "Thuốc B", "importPrice": 50_000}
                ],
            }
        ],
    )
    sales = FakeSalesClient(
        sales=[
            {
                "id": 20,
                "status": "COMPLETED",
                "paymentStatus": "PAID",
                "subtotal": 400_000,
                "discountAmount": 0,
                "totalPrice": 400_000,
                "createdAt": "2026-12-12T10:00:00+07:00",
                "details": [
                    {
                        "medicineId": 2,
                        "medicineName": "Thuốc B",
                        "unitName": "hộp",
                        "quantityBase": 10,
                        "lineTotal": 400_000,
                        "unitCost": 0,
                        "totalCost": 0,
                    }
                ],
            }
        ]
    )

    service = ReportService(core, sales, settings)
    res = await service.get_profit_analytics(
        from_date="2026-12-01", to_date="2026-12-19", now=FIXED_NOW
    )

    assert res.estimatedCostLinesCount == 1
    assert res.cogs == 500_000.0
    assert res.grossProfit == -100_000.0
    assert len(res.belowCostItems) == 1
    assert res.belowCostItems[0].lossAmount == 100_000.0
    assert res.belowCostItems[0].effectiveUnitPrice == 40_000.0
    assert res.belowCostItems[0].unitCost == 50_000.0


@pytest.mark.asyncio
async def test_profit_analytics_endpoint_and_inventory_values() -> None:
    settings = _make_settings()
    core = FakeCoreClient(
        stocks=[
            {
                "medicineId": 1,
                "medicineName": "Thuốc A",
                "availableQuantity": 40,
                "inventoryValue": 3_200_000,
                "availableInventoryValue": 3_200_000,
                "expiredInventoryValue": 0,
            }
        ],
        movements=[
            {
                "id": 1,
                "medicineId": 1,
                "movementType": "RECALL",
                "quantityChange": -5,
                "unitCost": 80_000,
                "totalCostValue": 400_000,
            }
        ],
    )
    sales = FakeSalesClient()
    app = create_app(settings)
    app.dependency_overrides[get_report_service] = lambda: ReportService(core, sales, settings)

    transport = httpx.ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        res_profit = await client.get("/api/report/profit-analytics?days=30")
        res_inv = await client.get("/api/report/inventory-analytics")

    assert res_profit.status_code == 200
    assert res_profit.json()["inventoryValue"] == 3_200_000.0
    assert res_profit.json()["recallLossValue"] == 400_000.0

    assert res_inv.status_code == 200
    assert res_inv.json()["totalInventoryValue"] == 3_200_000.0
    assert res_inv.json()["movementSummary"]["recallLossValue"] == 400_000.0


@pytest.mark.asyncio
async def test_revenue_custom_date_range_and_refunded_excluded() -> None:
    settings = _make_settings()
    core = FakeCoreClient()
    sales = FakeSalesClient(
        sales=[
            {
                "id": 1,
                "status": "COMPLETED",
                "paymentStatus": "PAID",
                "totalPrice": 100000,
                "createdAt": "2026-12-02T10:00:00+07:00",
            },
            {
                "id": 2,
                "status": "COMPLETED",
                "paymentStatus": "REFUNDED",
                "totalPrice": 999999,
                "createdAt": "2026-12-02T11:00:00+07:00",
            },
            {
                "id": 3,
                "status": "PENDING",
                "paymentStatus": "PENDING",
                "totalPrice": 50000,
                "createdAt": "2026-12-02T12:00:00+07:00",
            },
        ]
    )
    service = ReportService(core, sales, settings)
    points = await service.get_revenue_series(
        from_date="2026-12-01", to_date="2026-12-03", now=FIXED_NOW
    )
    assert [p.label for p in points] == ["1/12", "2/12", "3/12"]
    assert points[1].revenue == 100000.0
