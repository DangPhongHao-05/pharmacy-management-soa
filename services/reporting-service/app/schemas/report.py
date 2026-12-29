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


class HourlyPointResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    hour: int
    label: str
    orders: int
    revenue: float


class PaymentBreakdownItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    method: str
    label: str
    transactions: int
    amount: float
    sharePct: float


class CategoryRevenueItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    categoryName: str
    quantityBase: int
    revenue: float
    sharePct: float


class StaffPerformanceItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    userId: int
    username: str | None = None
    orders: int
    cancelledOrders: int
    totalDiscount: float
    netRevenue: float
    averageOrderValue: float
    isAnomaly: bool
    anomalyReasons: list[str]


class SalesAnalyticsResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    fromDate: str
    toDate: str
    periodDays: int
    grossRevenue: float
    totalDiscount: float
    netRevenue: float
    previousNetRevenue: float
    revenueGrowthPct: float | None
    completedOrders: int
    pendingOrders: int
    cancelledOrders: int
    averageOrderValue: float
    unpaidOrdersCount: int
    unpaidAmount: float
    loyaltyOrdersCount: int
    loyaltyOrderRatePct: float
    hourlyDistribution: list[HourlyPointResponse]
    paymentBreakdown: list[PaymentBreakdownItem]
    categoryBreakdown: list[CategoryRevenueItem]
    topMedicines: list[TopMedicineResponse]
    staffPerformance: list[StaffPerformanceItem]


class ExpiryTierCounts(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    expired: int
    days1To30: int
    days31To60: int
    days61To90: int


class ReorderSuggestionItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    medicineId: int
    medicineName: str
    baseUnit: str
    availableQuantity: int
    avgDailySold: float
    daysOfStockLeft: float | None
    status: str


class SlowMovingItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    medicineId: int
    medicineName: str
    baseUnit: str
    availableQuantity: int
    soldInWindow: int


class MovementSummaryResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    recallEvents: int
    recallQuantity: int
    adjustEvents: int
    adjustNetQuantity: int
    recallLossValue: float = 0.0


class InventoryAnalyticsResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    totalMedicines: int
    outOfStockCount: int
    lowStockCount: int
    expiringSoonCount: int
    totalInventoryValue: float = 0.0
    availableInventoryValue: float = 0.0
    expiringInventoryValue: float = 0.0
    expiredInventoryValue: float = 0.0
    expiryBuckets: ExpiryTierCounts
    expiringBatches: list[dict[str, Any]]
    lowStockItems: list[dict[str, Any]]
    reorderSuggestions: list[ReorderSuggestionItem]
    slowMovingMedicines: list[SlowMovingItem]
    movementSummary: MovementSummaryResponse


class SupplierBreakdownItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    supplierId: int
    supplierName: str
    receiptCount: int
    totalAmount: float
    sharePct: float


class ImportPriceChangeItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    medicineId: int
    medicineName: str
    previousPrice: float
    latestPrice: float
    changePct: float
    latestDate: str


class ProcurementAnalyticsResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    fromDate: str
    toDate: str
    totalImportValue: float
    confirmedReceipts: int
    pendingReceipts: int
    supplierBreakdown: list[SupplierBreakdownItem]
    priceChanges: list[ImportPriceChangeItem]


class LoyaltyTopCustomerItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    id: str
    phone: str
    fullName: str | None
    zaloLinked: bool
    totalPoints: int


class LoyaltyAnalyticsResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    totalCustomers: int
    zaloLinkedCount: int
    zaloLinkedRatePct: float
    totalActivePoints: int
    topCustomers: list[LoyaltyTopCustomerItem]


class ProfitSeriesPointResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    label: str
    revenue: float
    cogs: float
    grossProfit: float
    importCost: float
    netCashFlow: float


class MedicineProfitItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    medicineId: int
    medicineName: str
    soldQuantityBase: int
    revenue: float
    cogs: float
    grossProfit: float
    grossMarginPct: float


class CategoryProfitItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    categoryName: str
    revenue: float
    cogs: float
    grossProfit: float
    grossMarginPct: float


class BelowCostSaleItem(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    saleId: int
    medicineId: int
    medicineName: str
    unitName: str | None
    effectiveUnitPrice: float
    unitCost: float
    quantityBase: int
    lossAmount: float
    createdAt: str | None


class ProfitAnalyticsResponse(BaseModel):
    model_config = ConfigDict(populate_by_name=True)

    fromDate: str
    toDate: str
    periodDays: int
    netRevenue: float
    cogs: float
    grossProfit: float
    grossMarginPct: float
    previousGrossProfit: float
    grossProfitGrowthPct: float | None
    inventoryValue: float
    availableInventoryValue: float
    expiringInventoryValue: float
    expiredInventoryValue: float
    recallLossValue: float
    profitAfterRecallLoss: float
    paidRevenue: float
    totalImportSpend: float
    netCashFlow: float
    estimatedCostLinesCount: int
    isTruncated: bool = False
    dailySeries: list[ProfitSeriesPointResponse]
    topProfitMedicines: list[MedicineProfitItem]
    topMarginMedicines: list[MedicineProfitItem]
    categoryProfit: list[CategoryProfitItem]
    belowCostItems: list[BelowCostSaleItem]
