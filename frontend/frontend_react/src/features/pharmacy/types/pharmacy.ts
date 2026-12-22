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
  paymentStatus: "PENDING" | "PARTIAL" | "PAID" | "REFUNDED" | "UNPAID" | string;
  paidAt?: string | null;
  stockDeductedAt?: string | null;
  createdAt: string;
  creatorUserId: number;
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
