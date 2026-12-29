export interface MedicineCategory {
  id: number;
  name: string;
  slug: string;
}

export interface MedicineCatalog {
  id: number;
  categoryId: number;
  name: string;
  baseUnit: string;
  salePrice: number;
  status: "ACTIVE" | "INACTIVE" | string;
  imageUrl?: string | null;
  category?: MedicineCategory | null;
}

export interface MedicineUnit {
  id: number;
  medicineId: number;
  unitName: string;
  factor: number;
}

export interface UnitConversionResult {
  medicineId: number;
  medicineName: string;
  unitName: string;
  quantity: number;
  factor: number;
  baseUnit: string;
  baseQuantity: number;
}

export interface MedicineStockSummary {
  medicineId: number;
  categoryId?: number;
  categoryName?: string | null;
  medicineName: string;
  baseUnit: string;
  status: string;
  imageUrl?: string | null;
  totalQuantity: number;
  availableQuantity: number;
  expiredQuantity: number;
  salePrice?: number;
}

export interface BatchDetail {
  batchId: number;
  batchNumber: string;
  expiryDate: string;
  quantity: number;
  isExpired: boolean;
  daysUntilExpiry: number;
}

export interface ExpiryAlertBatch {
  batchId: number;
  medicineId: number;
  medicineName: string;
  baseUnit: string;
  batchNumber: string;
  expiryDate: string;
  quantity: number;
  daysUntilExpiry: number;
  alertLevel: string;
}

export interface LowStockAlert {
  medicineId: number;
  medicineName: string;
  baseUnit: string;
  availableQuantity: number;
  threshold: number;
}

export interface StockMovement {
  id: number;
  medicineId: number;
  medicineName: string;
  baseUnit: string;
  batchId: number;
  batchNumber: string;
  movementType: "IMPORT" | "SALE" | "ADJUST" | "RECALL" | string;
  quantityChange: number;
  referenceId?: number | null;
  createdBy?: number | null;
  createdAt: string;
}

export interface Supplier {
  id: number;
  name: string;
  phone?: string | null;
  address?: string | null;
}

export interface ImportDetail {
  id?: number;
  medicineId: number;
  medicineName?: string;
  batchNumber: string;
  expiryDate: string;
  quantity: number;
  importPrice: number;
}

export interface ImportReceipt {
  id: number;
  supplierId: number;
  supplierName?: string;
  creatorUserId: number;
  createdAt: string;
  status: "PENDING" | "CONFIRMED" | string;
  totalAmount: number;
  details: ImportDetail[];
}

export interface CreateImportPayload {
  supplierId: number;
  details: Array<{
    medicineId: number;
    batchNumber: string;
    expiryDate: string;
    quantity: number;
    importPrice: number;
  }>;
}

export type PaymentMethod =
  | "CASH"
  | "BANK_TRANSFER"
  | "CARD"
  | "E_WALLET"
  | "PAYOS";

export interface SaleDetail {
  id?: number;
  saleId?: number;
  medicineId: number;
  batchId: number;
  medicineName?: string;
  medicineUnitId?: number | null;
  unitName?: string;
  conversionFactor: number;
  quantity: number;
  quantityBase: number;
  unitPrice: number;
  lineTotal: number;
  unitCost?: number;
  totalCost?: number;
}

export interface PaymentRecord {
  id: number;
  saleId: number;
  method: string;
  amount: number;
  paymentStatus: string;
  transactionReference?: string | null;
  cashReceived?: number | null;
  changeAmount?: number | null;
  paidAt?: string | null;
  createdBy?: number | null;
}

export interface InvoiceInfo {
  id: number;
  saleId: number;
  invoiceNumber: string;
  issuedAt: string;
  totalAmount: number;
}

export interface SaleOrder {
  id: number;
  subtotal: number;
  discountAmount: number;
  totalPrice: number;
  status: "PENDING" | "COMPLETED" | "CANCELLED" | string;
  paymentStatus: "PENDING" | "PARTIAL" | "PAID" | "REFUNDED" | string;
  paidAt?: string | null;
  stockDeductedAt?: string | null;
  createdAt: string;
  creatorUserId: number;
  creatorUsername?: string | null;
  customerId?: string | null;
  customerPhone?: string | null;
  details?: SaleDetail[];
  payments?: PaymentRecord[];
  invoice?: InvoiceInfo | null;
}

export interface LoyaltyAwardSummary {
  customerId: string;
  pointsEarned: number;
  totalPoints: number;
}

export interface CustomerLoyalty {
  id: string;
  phone: string;
  fullName?: string | null;
  zaloChatId?: string | null;
  zaloLinked: boolean;
  totalPoints: number;
  createdAt: string;
  updatedAt: string;
}

export type PointTransactionType = "EARN" | "REDEEM" | "ADJUST" | string;

export interface PointTransaction {
  id: string;
  customerId: string;
  saleId?: string | null;
  pointsChange: number;
  type: PointTransactionType;
  orderAmount: number;
  note?: string | null;
  createdAt: string;
}

export interface CustomersPage {
  items: CustomerLoyalty[];
  total: number;
  limit: number;
  offset: number;
}

export interface CustomerDetail extends CustomerLoyalty {
  transactions: PointTransaction[];
  totalTransactions: number;
}

export interface PointTransactionsPage {
  customerId: string;
  totalPoints: number;
  items: PointTransaction[];
  total: number;
  limit: number;
  offset: number;
}

export interface ZaloLinkOtp {
  id: string;
  customerId: string;
  phone: string;
  otpCode: string;
  hasPendingZaloRequest: boolean;
  attempts: number;
  maxAttempts: number;
  expiresAt: string;
  createdAt: string;
}

export interface CustomerZaloOtpResponse {
  customerId: string;
  phone: string;
  zaloLinked: boolean;
  otp: ZaloLinkOtp | null;
}

export interface SalesPage {
  items: SaleOrder[];
  total: number;
  limit: number;
  offset: number;
}

export interface InvoicePayload {
  invoice?: InvoiceInfo;
  invoiceNumber: string;
  issuedAt: string;
  saleId: number;
  cashier?: { userId: number; username?: string | null };
  lines: SaleDetail[];
  subtotal: number;
  discountAmount: number;
  totalAmount: number;
  payments: PaymentRecord[];
  changeAmount?: number;
}

export interface PayosIntent {
  id: number;
  orderCode: number;
  saleId: number;
  amount: number;
  status: string;
  paymentLinkId?: string;
  checkoutUrl?: string;
  qrCode?: string;
  expiresAt?: string;
  createdAt?: string;
  sale?: SaleOrder;
  payment?: { paymentStatus: string };
}

export interface RevenuePoint {
  label: string;
  revenue: number;
  importCost: number;
}

export interface TopMedicine {
  medicineName: string;
  soldQuantity: number;
  revenue: number;
}

export interface ReportSummary {
  todayRevenue: number;
  monthRevenue: number;
  todayOrders: number;
  totalMedicines: number;
  expiringSoonCount: number;
  lowStockCount: number;
  revenuePoints?: RevenuePoint[];
  topMedicines?: TopMedicine[];
}

export interface InventoryReport {
  totalMedicines: number;
  expiringSoonCount: number;
  lowStockCount: number;
  expiringBatches: ExpiryAlertBatch[];
  lowStockItems: LowStockAlert[];
}

export interface HourlyPoint {
  hour: number;
  label: string;
  orders: number;
  revenue: number;
}

export interface PaymentBreakdownItem {
  method: string;
  label: string;
  transactions: number;
  amount: number;
  sharePct: number;
}

export interface CategoryRevenueItem {
  categoryName: string;
  quantityBase: number;
  revenue: number;
  sharePct: number;
}

export interface StaffPerformanceItem {
  userId: number;
  username?: string | null;
  orders: number;
  cancelledOrders: number;
  totalDiscount: number;
  netRevenue: number;
  averageOrderValue: number;
  isAnomaly: boolean;
  anomalyReasons: string[];
}

export interface SalesAnalytics {
  fromDate: string;
  toDate: string;
  periodDays: number;
  grossRevenue: number;
  totalDiscount: number;
  netRevenue: number;
  previousNetRevenue: number;
  revenueGrowthPct: number | null;
  completedOrders: number;
  pendingOrders: number;
  cancelledOrders: number;
  averageOrderValue: number;
  unpaidOrdersCount: number;
  unpaidAmount: number;
  loyaltyOrdersCount: number;
  loyaltyOrderRatePct: number;
  hourlyDistribution: HourlyPoint[];
  paymentBreakdown: PaymentBreakdownItem[];
  categoryBreakdown: CategoryRevenueItem[];
  topMedicines: TopMedicine[];
  staffPerformance: StaffPerformanceItem[];
}

export interface ExpiryTierCounts {
  expired: number;
  days1To30: number;
  days31To60: number;
  days61To90: number;
}

export interface ReorderSuggestionItem {
  medicineId: number;
  medicineName: string;
  baseUnit: string;
  availableQuantity: number;
  avgDailySold: number;
  daysOfStockLeft: number | null;
  status: "CRITICAL" | "WARN" | "OK" | string;
}

export interface SlowMovingItem {
  medicineId: number;
  medicineName: string;
  baseUnit: string;
  availableQuantity: number;
  soldInWindow: number;
}

export interface MovementSummary {
  recallEvents: number;
  recallQuantity: number;
  adjustEvents: number;
  adjustNetQuantity: number;
  recallLossValue?: number;
}

export interface TieredExpiryBatch extends ExpiryAlertBatch {
  tier?: "EXPIRED" | "D1_30" | "D31_60" | "D61_90" | string;
  unitCost?: number;
  stockValue?: number;
}

export interface InventoryAnalytics {
  totalMedicines: number;
  outOfStockCount: number;
  lowStockCount: number;
  expiringSoonCount: number;
  totalInventoryValue?: number;
  availableInventoryValue?: number;
  expiringInventoryValue?: number;
  expiredInventoryValue?: number;
  expiryBuckets: ExpiryTierCounts;
  expiringBatches: TieredExpiryBatch[];
  lowStockItems: LowStockAlert[];
  reorderSuggestions: ReorderSuggestionItem[];
  slowMovingMedicines: SlowMovingItem[];
  movementSummary: MovementSummary;
}

export interface SupplierBreakdownItem {
  supplierId: number;
  supplierName: string;
  receiptCount: number;
  totalAmount: number;
  sharePct: number;
}

export interface ImportPriceChangeItem {
  medicineId: number;
  medicineName: string;
  previousPrice: number;
  latestPrice: number;
  changePct: number;
  latestDate: string;
}

export interface ProcurementAnalytics {
  fromDate: string;
  toDate: string;
  totalImportValue: number;
  confirmedReceipts: number;
  pendingReceipts: number;
  supplierBreakdown: SupplierBreakdownItem[];
  priceChanges: ImportPriceChangeItem[];
}

export interface LoyaltyTopCustomerItem {
  id: string;
  phone: string;
  fullName?: string | null;
  zaloLinked: boolean;
  totalPoints: number;
}

export interface LoyaltyAnalytics {
  totalCustomers: number;
  zaloLinkedCount: number;
  zaloLinkedRatePct: number;
  totalActivePoints: number;
  topCustomers: LoyaltyTopCustomerItem[];
}

export interface ProfitSeriesPoint {
  label: string;
  revenue: number;
  cogs: number;
  grossProfit: number;
  importCost: number;
  netCashFlow: number;
}

export interface MedicineProfitItem {
  medicineId: number;
  medicineName: string;
  soldQuantityBase: number;
  revenue: number;
  cogs: number;
  grossProfit: number;
  grossMarginPct: number;
}

export interface CategoryProfitItem {
  categoryName: string;
  revenue: number;
  cogs: number;
  grossProfit: number;
  grossMarginPct: number;
}

export interface BelowCostSaleItem {
  saleId: number;
  medicineId: number;
  medicineName: string;
  unitName?: string | null;
  effectiveUnitPrice: number;
  unitCost: number;
  quantityBase: number;
  lossAmount: number;
  createdAt?: string | null;
}

export interface ProfitAnalytics {
  fromDate: string;
  toDate: string;
  periodDays: number;
  netRevenue: number;
  cogs: number;
  grossProfit: number;
  grossMarginPct: number;
  previousGrossProfit: number;
  grossProfitGrowthPct: number | null;
  inventoryValue: number;
  availableInventoryValue: number;
  expiringInventoryValue: number;
  expiredInventoryValue: number;
  recallLossValue: number;
  profitAfterRecallLoss: number;
  paidRevenue: number;
  totalImportSpend: number;
  netCashFlow: number;
  estimatedCostLinesCount: number;
  dailySeries: ProfitSeriesPoint[];
  topProfitMedicines: MedicineProfitItem[];
  topMarginMedicines: MedicineProfitItem[];
  categoryProfit: CategoryProfitItem[];
  belowCostItems: BelowCostSaleItem[];
}

export interface UserAdminRecord {
  id: number;
  username: string;
  email?: string | null;
  email_verified?: boolean;
  display_name?: string | null;
  avatar_url?: string | null;
  provider?: string;
  role: "MANAGER" | "STAFF" | string;
  status: "ACTIVE" | "INACTIVE" | string;
  joined_at?: string;
}

export interface AuthInstanceInfo {
  instanceId?: string;
  hostname?: string;
  ip?: string;
  port?: number;
  requestCount?: number;
  timestamp?: string;
}

export interface ReportHealthInfo {
  status: string;
  service: string;
}
