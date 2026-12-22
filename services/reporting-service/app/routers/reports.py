from fastapi import APIRouter, Depends, HTTPException, Query, Request

from app.clients.base import extract_forward_headers
from app.clients.core_client import CoreClient
from app.clients.sales_client import SalesClient
from app.config import Settings, get_settings
from app.schemas.report import (
    InventoryReportResponse,
    ReportSummaryResponse,
    RevenuePointResponse,
    TopMedicineResponse,
)
from app.services.report_service import ReportService


def require_manager(request: Request) -> None:
    settings: Settings = getattr(request.app.state, "settings", None) or get_settings()
    raw_role = request.headers.get("x-user-role")
    if raw_role is not None and raw_role.strip() != "":
        normalized = raw_role.strip().upper()
        if normalized.startswith("ROLE_"):
            normalized = normalized[5:]
        if normalized != "MANAGER":
            raise HTTPException(
                status_code=403,
                detail="Bạn không có quyền xem báo cáo (yêu cầu quyền MANAGER).",
            )
        return

    if not settings.allow_dev_user_fallback:
        raise HTTPException(
            status_code=403,
            detail="Bạn không có quyền xem báo cáo (yêu cầu quyền MANAGER).",
        )


router = APIRouter(
    prefix="/api/report",
    tags=["Reports"],
    dependencies=[Depends(require_manager)],
)


def get_report_service(request: Request) -> ReportService:
    settings: Settings = getattr(request.app.state, "settings", None) or get_settings()
    http_client = request.app.state.http_client
    core_client = CoreClient(http_client, settings.core_service_url)
    sales_client = SalesClient(http_client, settings.sales_service_url)
    return ReportService(core_client, sales_client, settings)


def _forward_headers(request: Request) -> dict[str, str]:
    settings: Settings = getattr(request.app.state, "settings", None) or get_settings()
    return extract_forward_headers(request.headers, settings)


@router.get("/summary", response_model=ReportSummaryResponse)
async def get_summary(
    request: Request,
    expiringDays: int = Query(default=90, ge=0, le=3650),
    lowStockThreshold: int = Query(default=50, ge=0),
    completedOnly: bool = Query(default=False),
    service: ReportService = Depends(get_report_service),
) -> ReportSummaryResponse:
    headers = _forward_headers(request)
    return await service.get_summary(
        headers,
        expiring_days=expiringDays,
        low_stock_threshold=lowStockThreshold,
        completed_only=completedOnly,
    )


@router.get("/revenue", response_model=list[RevenuePointResponse])
async def get_revenue_series(
    request: Request,
    days: int = Query(default=7, ge=1, le=90),
    completedOnly: bool = Query(default=False),
    service: ReportService = Depends(get_report_service),
) -> list[RevenuePointResponse]:
    headers = _forward_headers(request)
    return await service.get_revenue_series(
        headers,
        days=days,
        completed_only=completedOnly,
    )


@router.get("/top-medicines", response_model=list[TopMedicineResponse])
async def get_top_medicines(
    request: Request,
    limit: int = Query(default=5, ge=1, le=50),
    days: int = Query(default=30, ge=1, le=365),
    completedOnly: bool = Query(default=False),
    service: ReportService = Depends(get_report_service),
) -> list[TopMedicineResponse]:
    headers = _forward_headers(request)
    return await service.get_top_medicines(
        headers,
        limit=limit,
        days=days,
        completed_only=completedOnly,
    )


@router.get("/inventory", response_model=InventoryReportResponse)
async def get_inventory_report(
    request: Request,
    expiringDays: int = Query(default=90, ge=0, le=3650),
    lowStockThreshold: int = Query(default=50, ge=0),
    service: ReportService = Depends(get_report_service),
) -> InventoryReportResponse:
    headers = _forward_headers(request)
    return await service.get_inventory_report(
        headers,
        expiring_days=expiringDays,
        low_stock_threshold=lowStockThreshold,
    )
