import 'package:flutter/foundation.dart';

class ApiConstants {
  ApiConstants._();

  static String get _localHost {
    if (kIsWeb) return 'localhost';
    if (defaultTargetPlatform == TargetPlatform.android) return '10.0.2.2';
    return 'localhost';
  }

  // Base URLs for SOA services (overrideable via --dart-define)
  static String get authBaseUrl {
    const env = String.fromEnvironment('AUTH_BASE_URL');
    return env.isNotEmpty ? env : 'http://$_localHost:8080';
  }

  static String get coreBaseUrl {
    const env = String.fromEnvironment('CORE_BASE_URL');
    return env.isNotEmpty ? env : 'http://$_localHost:5000';
  }

  static String get salesBaseUrl {
    const env = String.fromEnvironment('SALES_BASE_URL');
    return env.isNotEmpty ? env : 'http://$_localHost:3000';
  }

  static String get reportingBaseUrl {
    const env = String.fromEnvironment('REPORTING_BASE_URL');
    return env.isNotEmpty ? env : 'http://$_localHost:4000';
  }

  // Auth Service (/api/auth)
  static const String signIn = '/api/auth/signin';
  static const String signUp = '/api/auth/signup';
  static const String signOut = '/api/auth/signout';
  static const String refreshToken = '/api/auth/refresh';
  static const String validateToken = '/api/auth/validate';
  // Placeholder Auth/User management endpoints (SRS §2.5)
  static const String currentUser = '/api/auth/me';
  static const String users = '/api/users';

  // Core Service - Inventory (/api/inventory)
  static const String inventoryStocks = '/api/inventory/stocks';
  static String medicineBatches(int medicineId) =>
      '/api/inventory/medicines/$medicineId/batches';
  static const String expiringAlerts = '/api/inventory/alerts/expiring';
  static const String lowStockAlerts = '/api/inventory/alerts/low-stock';
  static const String inventoryAdjustments = '/api/inventory/adjustments';
  static const String inventoryMovements = '/api/inventory/movements';

  // Core Service - Import Receipts (/api/import-receipts)
  static const String importReceipts = '/api/import-receipts';
  static String importReceiptById(int id) => '/api/import-receipts/$id';
  static String confirmImportReceipt(int id) =>
      '/api/import-receipts/$id/confirm';

  // Core Service - Categories, Suppliers & Unit Conversions
  static const String medicineCategories = '/api/MedicineCategories';
  static String medicineCategoryById(int id) => '/api/MedicineCategories/$id';
  static const String suppliers = '/api/Supplier';
  static String supplierById(int id) => '/api/Supplier/$id';
  static const String unitConversions = '/api/UnitConversion';
  static String unitConversionsByMedicine(int medicineId) =>
      '/api/UnitConversion/$medicineId';
  static String unitConversionById(int id) => '/api/UnitConversion/$id';
  static const String unitConversionConvert = '/api/UnitConversion/convert';

  // Placeholder Core Service endpoints (SRS §2.1, §2.2, §4.1)
  static const String medicines = '/api/medicines';
  static String medicineById(int id) => '/api/medicines/$id';
  static String medicineUnits(int medicineId) =>
      '/api/medicines/$medicineId/units';
  static const String employees = '/api/employees';

  // Sales Service (/api/sales)
  static const String sales = '/api/sales';
  static String saleById(int saleId) => '/api/sales/$saleId';
  static String cancelSale(int saleId) => '/api/sales/$saleId/cancel';
  static String saleInvoice(int saleId) => '/api/sales/$saleId/invoice';
  static String salePayments(int saleId) => '/api/sales/$saleId/payments';
  static String salePayos(int saleId) => '/api/sales/$saleId/payments/payos';
  static String salePayosStatus(int saleId, int orderCode) =>
      '/api/sales/$saleId/payments/payos/$orderCode';
  static String salePayosCancel(int saleId, int orderCode) =>
      '/api/sales/$saleId/payments/payos/$orderCode/cancel';

  // Placeholder Reporting Service endpoints (SRS §2.4, §4.4)
  static const String reportSummary = '/api/reports/summary';
  static const String reportRevenue = '/api/reports/revenue';
  static const String reportTopMedicines = '/api/reports/top-medicines';
}
