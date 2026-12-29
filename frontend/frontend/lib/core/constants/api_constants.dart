import 'package:flutter/foundation.dart';

class ApiConstants {
  ApiConstants._();

  static String get _localHost {
    if (kIsWeb) return 'localhost';
    if (defaultTargetPlatform == TargetPlatform.android) return '10.0.2.2';
    return 'localhost';
  }

  // API Gateway base URL (overrideable via --dart-define)
  static String get gatewayBaseUrl {
    const env = String.fromEnvironment('GATEWAY_BASE_URL');
    return env.isNotEmpty ? env : 'http://$_localHost:8000';
  }

  // Base URLs for SOA services (default to API Gateway, overrideable via --dart-define)
  static String get authBaseUrl {
    const env = String.fromEnvironment('AUTH_BASE_URL');
    return env.isNotEmpty ? env : gatewayBaseUrl;
  }

  static String get coreBaseUrl {
    const env = String.fromEnvironment('CORE_BASE_URL');
    return env.isNotEmpty ? env : gatewayBaseUrl;
  }

  static String get salesBaseUrl {
    const env = String.fromEnvironment('SALES_BASE_URL');
    return env.isNotEmpty ? env : gatewayBaseUrl;
  }

  static String get reportingBaseUrl {
    const env = String.fromEnvironment('REPORTING_BASE_URL');
    return env.isNotEmpty ? env : gatewayBaseUrl;
  }

  // Auth Service (/api/auth)
  static const String signIn = '/api/auth/signin';
  static const String signUp = '/api/auth/signup';
  static const String signOut = '/api/auth/signout';
  static const String refreshToken = '/api/auth/refresh';
  static const String validateToken = '/api/auth/validate';
  static const String currentUser = '/api/auth/user';
  static const String updateProfile = '/api/auth/profile';
  static const String changePassword = '/api/auth/change-password';
  static const String sendEmailVerification =
      '/api/auth/email/send-verification';
  static const String verifyEmail = '/api/auth/email/verify';
  static const String updateTwoFactor = '/api/auth/2fa';
  static const String sendEnableTwoFactorCode =
      '/api/auth/2fa/enable/send-code';
  static const String confirmEnableTwoFactor = '/api/auth/2fa/enable/confirm';
  static const String sendDisableTwoFactorCode =
      '/api/auth/2fa/disable/send-code';
  static const String confirmDisableTwoFactor = '/api/auth/2fa/disable/confirm';
  static const String verifyTwoFactorSignIn = '/api/auth/2fa/verify-signin';
  static const String resendTwoFactorSignIn = '/api/auth/2fa/resend-signin';
  static const String authInstance = '/api/auth/instance';
  static const String users = '/api/auth/users';
  static const String sessions = '/api/auth/sessions';
  static const String revokeOtherSessions = '/api/auth/sessions/others';
  static String revokeSession(String sessionId) =>
      '/api/auth/sessions/${Uri.encodeComponent(sessionId)}';
  static String lockUser(int id) => '/api/auth/users/$id/lock';
  static String unlockUser(int id) => '/api/auth/users/$id/unlock';

  // Core Service - Inventory (/api/core/inventory)
  static const String inventoryStocks = '/api/core/inventory/stocks';
  static String medicineBatches(int medicineId) =>
      '/api/core/inventory/medicines/$medicineId/batches';
  static const String expiringAlerts = '/api/core/inventory/alerts/expiring';
  static const String lowStockAlerts = '/api/core/inventory/alerts/low-stock';
  static const String inventoryAdjustments = '/api/core/inventory/adjustments';
  static const String inventoryMovements = '/api/core/inventory/movements';

  // Core Service - Import Receipts (/api/core/import-receipts)
  static const String importReceipts = '/api/core/import-receipts';
  static String importReceiptById(int id) => '/api/core/import-receipts/$id';
  static String confirmImportReceipt(int id) =>
      '/api/core/import-receipts/$id/confirm';

  // Core Service - Categories, Suppliers & Unit Conversions
  static const String medicineCategories = '/api/core/MedicineCategories';
  static String medicineCategoryById(int id) =>
      '/api/core/MedicineCategories/$id';
  static const String suppliers = '/api/core/Supplier';
  static String supplierById(int id) => '/api/core/Supplier/$id';
  static const String unitConversions = '/api/core/UnitConversion';
  static String unitConversionsByMedicine(int medicineId) =>
      '/api/core/UnitConversion/$medicineId';
  static String unitConversionById(int id) => '/api/core/UnitConversion/$id';
  static const String unitConversionConvert = '/api/core/UnitConversion/convert';

  // Core Service - Medicines & Employees
  static const String medicines = '/api/core/medicines';
  static String medicineById(int id) => '/api/core/medicines/$id';
  static String toggleMedicineStatus(int id) =>
      '/api/core/medicines/$id/toggle-status';
  static String medicineUnits(int medicineId) =>
      '/api/core/medicines/$medicineId/units';
  static const String employees = '/api/core/employees';

  // Sales Service (/api/sale/sales)
  static const String sales = '/api/sale/sales';
  static String saleById(int saleId) => '/api/sale/sales/$saleId';
  static String cancelSale(int saleId) => '/api/sale/sales/$saleId/cancel';
  static String saleInvoice(int saleId) => '/api/sale/sales/$saleId/invoice';
  static String salePayments(int saleId) => '/api/sale/sales/$saleId/payments';
  static String salePayos(int saleId) =>
      '/api/sale/sales/$saleId/payments/payos';
  static String salePayosStatus(int saleId, int orderCode) =>
      '/api/sale/sales/$saleId/payments/payos/$orderCode';
  static String salePayosCancel(int saleId, int orderCode) =>
      '/api/sale/sales/$saleId/payments/payos/$orderCode/cancel';

  // Sales Service - Customers & Loyalty (/api/sale/customers)
  static const String customers = '/api/sale/customers';
  static String customerById(String id) => '/api/sale/customers/$id';
  static String customerPoints(String id) => '/api/sale/customers/$id/points';
  static String customerRedeemPoints(String id) =>
      '/api/sale/customers/$id/points/redeem';
  static String customerAdjustPoints(String id) =>
      '/api/sale/customers/$id/points/adjust';
  static String customerZaloOtp(String id) =>
      '/api/sale/customers/$id/zalo-otp';

  // Reporting Service endpoints (FastAPI)
  static const String reportHealth = '/api/report/health';
  static const String reportSummary = '/api/report/summary';
  static const String reportRevenue = '/api/report/revenue';
  static const String reportTopMedicines = '/api/report/top-medicines';
  static const String reportInventory = '/api/report/inventory';
  static const String reportSalesAnalytics = '/api/report/sales-analytics';
  static const String reportInventoryAnalytics =
      '/api/report/inventory-analytics';
  static const String reportProcurementAnalytics =
      '/api/report/procurement-analytics';
  static const String reportLoyaltyAnalytics = '/api/report/loyalty-analytics';
  static const String reportProfitAnalytics = '/api/report/profit-analytics';
}
