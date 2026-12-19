from typing import Any

from pydantic import BaseModel, ConfigDict


class HealthResponse(BaseModel):
    status: str
    service: str


class ReportSummaryResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    todayRevenue: float
    monthRevenue: float
    todayOrders: int
    totalMedicines: int
    expiringSoonCount: int
    lowStockCount: int


class RevenuePointResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    label: str
    revenue: float
    importCost: float


class TopMedicineResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    medicineName: str
    soldQuantity: int
    revenue: float


class InventoryReportResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    totalMedicines: int
    expiringSoonCount: int
    lowStockCount: int
    expiringBatches: list[dict[str, Any]]
    lowStockItems: list[dict[str, Any]]
