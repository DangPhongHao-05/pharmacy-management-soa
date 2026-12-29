import 'inventory_alert_model.dart';
import 'report_model.dart';

class HourlyPointModel {
  final int hour;
  final String label;
  final int orders;
  final double revenue;

  const HourlyPointModel({
    required this.hour,
    required this.label,
    required this.orders,
    required this.revenue,
  });

  factory HourlyPointModel.fromJson(Map<String, dynamic> json) {
    return HourlyPointModel(
      hour: (json['hour'] as num?)?.toInt() ?? 0,
      label: json['label']?.toString() ?? '',
      orders: (json['orders'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
    );
  }
}

class PaymentBreakdownItemModel {
  final String method;
  final String label;
  final int transactions;
  final double amount;
  final double sharePct;

  const PaymentBreakdownItemModel({
    required this.method,
    required this.label,
    required this.transactions,
    required this.amount,
    required this.sharePct,
  });

  factory PaymentBreakdownItemModel.fromJson(Map<String, dynamic> json) {
    return PaymentBreakdownItemModel(
      method: json['method']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      transactions: (json['transactions'] as num?)?.toInt() ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      sharePct: (json['sharePct'] as num?)?.toDouble() ?? 0,
    );
  }
}

class CategoryRevenueItemModel {
  final String categoryName;
  final int quantityBase;
  final double revenue;
  final double sharePct;

  const CategoryRevenueItemModel({
    required this.categoryName,
    required this.quantityBase,
    required this.revenue,
    required this.sharePct,
  });

  factory CategoryRevenueItemModel.fromJson(Map<String, dynamic> json) {
    return CategoryRevenueItemModel(
      categoryName: json['categoryName']?.toString() ?? '',
      quantityBase: (json['quantityBase'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
      sharePct: (json['sharePct'] as num?)?.toDouble() ?? 0,
    );
  }
}

class StaffPerformanceItemModel {
  final int userId;
  final int orders;
  final int cancelledOrders;
  final double totalDiscount;
  final double netRevenue;
  final double averageOrderValue;
  final bool isAnomaly;
  final List<String> anomalyReasons;

  const StaffPerformanceItemModel({
    required this.userId,
    required this.orders,
    required this.cancelledOrders,
    required this.totalDiscount,
    required this.netRevenue,
    required this.averageOrderValue,
    required this.isAnomaly,
    required this.anomalyReasons,
  });

  factory StaffPerformanceItemModel.fromJson(Map<String, dynamic> json) {
    return StaffPerformanceItemModel(
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      orders: (json['orders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (json['cancelledOrders'] as num?)?.toInt() ?? 0,
      totalDiscount: (json['totalDiscount'] as num?)?.toDouble() ?? 0,
      netRevenue: (json['netRevenue'] as num?)?.toDouble() ?? 0,
      averageOrderValue: (json['averageOrderValue'] as num?)?.toDouble() ?? 0,
      isAnomaly: json['isAnomaly'] as bool? ?? false,
      anomalyReasons: (json['anomalyReasons'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class SalesAnalyticsModel {
  final String fromDate;
  final String toDate;
  final int periodDays;
  final double grossRevenue;
  final double totalDiscount;
  final double netRevenue;
  final double previousNetRevenue;
  final double? revenueGrowthPct;
  final int completedOrders;
  final int pendingOrders;
  final int cancelledOrders;
  final double averageOrderValue;
  final int unpaidOrdersCount;
  final double unpaidAmount;
  final int loyaltyOrdersCount;
  final double loyaltyOrderRatePct;
  final List<HourlyPointModel> hourlyDistribution;
  final List<PaymentBreakdownItemModel> paymentBreakdown;
  final List<CategoryRevenueItemModel> categoryBreakdown;
  final List<TopMedicineModel> topMedicines;
  final List<StaffPerformanceItemModel> staffPerformance;

  const SalesAnalyticsModel({
    required this.fromDate,
    required this.toDate,
    required this.periodDays,
    required this.grossRevenue,
    required this.totalDiscount,
    required this.netRevenue,
    required this.previousNetRevenue,
    this.revenueGrowthPct,
    required this.completedOrders,
    required this.pendingOrders,
    required this.cancelledOrders,
    required this.averageOrderValue,
    required this.unpaidOrdersCount,
    required this.unpaidAmount,
    required this.loyaltyOrdersCount,
    required this.loyaltyOrderRatePct,
    required this.hourlyDistribution,
    required this.paymentBreakdown,
    required this.categoryBreakdown,
    required this.topMedicines,
    required this.staffPerformance,
  });

  factory SalesAnalyticsModel.fromJson(Map<String, dynamic> json) {
    return SalesAnalyticsModel(
      fromDate: json['fromDate']?.toString() ?? '',
      toDate: json['toDate']?.toString() ?? '',
      periodDays: (json['periodDays'] as num?)?.toInt() ?? 0,
      grossRevenue: (json['grossRevenue'] as num?)?.toDouble() ?? 0,
      totalDiscount: (json['totalDiscount'] as num?)?.toDouble() ?? 0,
      netRevenue: (json['netRevenue'] as num?)?.toDouble() ?? 0,
      previousNetRevenue: (json['previousNetRevenue'] as num?)?.toDouble() ?? 0,
      revenueGrowthPct: (json['revenueGrowthPct'] as num?)?.toDouble(),
      completedOrders: (json['completedOrders'] as num?)?.toInt() ?? 0,
      pendingOrders: (json['pendingOrders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (json['cancelledOrders'] as num?)?.toInt() ?? 0,
      averageOrderValue: (json['averageOrderValue'] as num?)?.toDouble() ?? 0,
      unpaidOrdersCount: (json['unpaidOrdersCount'] as num?)?.toInt() ?? 0,
      unpaidAmount: (json['unpaidAmount'] as num?)?.toDouble() ?? 0,
      loyaltyOrdersCount: (json['loyaltyOrdersCount'] as num?)?.toInt() ?? 0,
      loyaltyOrderRatePct:
          (json['loyaltyOrderRatePct'] as num?)?.toDouble() ?? 0,
      hourlyDistribution: (json['hourlyDistribution'] as List<dynamic>? ?? [])
          .map((e) => HourlyPointModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      paymentBreakdown: (json['paymentBreakdown'] as List<dynamic>? ?? [])
          .map(
            (e) =>
                PaymentBreakdownItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      categoryBreakdown: (json['categoryBreakdown'] as List<dynamic>? ?? [])
          .map(
            (e) => CategoryRevenueItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      topMedicines: (json['topMedicines'] as List<dynamic>? ?? [])
          .map(
            (e) => TopMedicineModel(
              medicineName: e['medicineName']?.toString() ?? '',
              soldQuantity: (e['soldQuantity'] as num?)?.toInt() ?? 0,
              revenue: (e['revenue'] as num?)?.toDouble() ?? 0,
            ),
          )
          .toList(),
      staffPerformance: (json['staffPerformance'] as List<dynamic>? ?? [])
          .map(
            (e) =>
                StaffPerformanceItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class ExpiryTierCountsModel {
  final int expired;
  final int days1To30;
  final int days31To60;
  final int days61To90;

  const ExpiryTierCountsModel({
    required this.expired,
    required this.days1To30,
    required this.days31To60,
    required this.days61To90,
  });

  factory ExpiryTierCountsModel.fromJson(Map<String, dynamic> json) {
    return ExpiryTierCountsModel(
      expired: (json['expired'] as num?)?.toInt() ?? 0,
      days1To30: (json['days1To30'] as num?)?.toInt() ?? 0,
      days31To60: (json['days31To60'] as num?)?.toInt() ?? 0,
      days61To90: (json['days61To90'] as num?)?.toInt() ?? 0,
    );
  }
}

class ReorderSuggestionItemModel {
  final int medicineId;
  final String medicineName;
  final String baseUnit;
  final int availableQuantity;
  final double avgDailySold;
  final double? daysOfStockLeft;
  final String status;

  const ReorderSuggestionItemModel({
    required this.medicineId,
    required this.medicineName,
    required this.baseUnit,
    required this.availableQuantity,
    required this.avgDailySold,
    this.daysOfStockLeft,
    required this.status,
  });

  factory ReorderSuggestionItemModel.fromJson(Map<String, dynamic> json) {
    return ReorderSuggestionItemModel(
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName']?.toString() ?? '',
      baseUnit: json['baseUnit']?.toString() ?? '',
      availableQuantity: (json['availableQuantity'] as num?)?.toInt() ?? 0,
      avgDailySold: (json['avgDailySold'] as num?)?.toDouble() ?? 0,
      daysOfStockLeft: (json['daysOfStockLeft'] as num?)?.toDouble(),
      status: json['status']?.toString() ?? 'OK',
    );
  }
}

class SlowMovingItemModel {
  final int medicineId;
  final String medicineName;
  final String baseUnit;
  final int availableQuantity;
  final int soldInWindow;

  const SlowMovingItemModel({
    required this.medicineId,
    required this.medicineName,
    required this.baseUnit,
    required this.availableQuantity,
    required this.soldInWindow,
  });

  factory SlowMovingItemModel.fromJson(Map<String, dynamic> json) {
    return SlowMovingItemModel(
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName']?.toString() ?? '',
      baseUnit: json['baseUnit']?.toString() ?? '',
      availableQuantity: (json['availableQuantity'] as num?)?.toInt() ?? 0,
      soldInWindow: (json['soldInWindow'] as num?)?.toInt() ?? 0,
    );
  }
}

class MovementSummaryModel {
  final int recallEvents;
  final int recallQuantity;
  final int adjustEvents;
  final int adjustNetQuantity;
  final double recallLossValue;

  const MovementSummaryModel({
    required this.recallEvents,
    required this.recallQuantity,
    required this.adjustEvents,
    required this.adjustNetQuantity,
    required this.recallLossValue,
  });

  factory MovementSummaryModel.fromJson(Map<String, dynamic> json) {
    return MovementSummaryModel(
      recallEvents: (json['recallEvents'] as num?)?.toInt() ?? 0,
      recallQuantity: (json['recallQuantity'] as num?)?.toInt() ?? 0,
      adjustEvents: (json['adjustEvents'] as num?)?.toInt() ?? 0,
      adjustNetQuantity: (json['adjustNetQuantity'] as num?)?.toInt() ?? 0,
      recallLossValue: (json['recallLossValue'] as num?)?.toDouble() ?? 0,
    );
  }
}

class TieredExpiryBatchModel {
  final int batchId;
  final int medicineId;
  final String medicineName;
  final String baseUnit;
  final String batchNumber;
  final DateTime expiryDate;
  final int quantity;
  final int daysUntilExpiry;
  final String alertLevel;
  final String? tier;
  final double? unitCost;
  final double? stockValue;

  const TieredExpiryBatchModel({
    required this.batchId,
    required this.medicineId,
    required this.medicineName,
    required this.baseUnit,
    required this.batchNumber,
    required this.expiryDate,
    required this.quantity,
    required this.daysUntilExpiry,
    required this.alertLevel,
    this.tier,
    this.unitCost,
    this.stockValue,
  });

  factory TieredExpiryBatchModel.fromJson(Map<String, dynamic> json) {
    return TieredExpiryBatchModel(
      batchId: (json['batchId'] as num?)?.toInt() ?? 0,
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName']?.toString() ?? '',
      baseUnit: json['baseUnit']?.toString() ?? '',
      batchNumber: json['batchNumber']?.toString() ?? '',
      expiryDate: DateTime.tryParse(json['expiryDate']?.toString() ?? '') ??
          DateTime.now(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      daysUntilExpiry: (json['daysUntilExpiry'] as num?)?.toInt() ?? 0,
      alertLevel: json['alertLevel']?.toString() ?? '',
      tier: json['tier'] as String?,
      unitCost: (json['unitCost'] as num?)?.toDouble(),
      stockValue: (json['stockValue'] as num?)?.toDouble(),
    );
  }
}

class InventoryAnalyticsModel {
  final int totalMedicines;
  final int outOfStockCount;
  final int lowStockCount;
  final int expiringSoonCount;
  final double totalInventoryValue;
  final double availableInventoryValue;
  final double expiringInventoryValue;
  final double expiredInventoryValue;
  final ExpiryTierCountsModel expiryBuckets;
  final List<TieredExpiryBatchModel> expiringBatches;
  final List<LowStockAlertModel> lowStockItems;
  final List<ReorderSuggestionItemModel> reorderSuggestions;
  final List<SlowMovingItemModel> slowMovingMedicines;
  final MovementSummaryModel movementSummary;

  const InventoryAnalyticsModel({
    required this.totalMedicines,
    required this.outOfStockCount,
    required this.lowStockCount,
    required this.expiringSoonCount,
    required this.totalInventoryValue,
    required this.availableInventoryValue,
    required this.expiringInventoryValue,
    required this.expiredInventoryValue,
    required this.expiryBuckets,
    required this.expiringBatches,
    required this.lowStockItems,
    required this.reorderSuggestions,
    required this.slowMovingMedicines,
    required this.movementSummary,
  });

  factory InventoryAnalyticsModel.fromJson(Map<String, dynamic> json) {
    return InventoryAnalyticsModel(
      totalMedicines: (json['totalMedicines'] as num?)?.toInt() ?? 0,
      outOfStockCount: (json['outOfStockCount'] as num?)?.toInt() ?? 0,
      lowStockCount: (json['lowStockCount'] as num?)?.toInt() ?? 0,
      expiringSoonCount: (json['expiringSoonCount'] as num?)?.toInt() ?? 0,
      totalInventoryValue:
          (json['totalInventoryValue'] as num?)?.toDouble() ?? 0,
      availableInventoryValue:
          (json['availableInventoryValue'] as num?)?.toDouble() ?? 0,
      expiringInventoryValue:
          (json['expiringInventoryValue'] as num?)?.toDouble() ?? 0,
      expiredInventoryValue:
          (json['expiredInventoryValue'] as num?)?.toDouble() ?? 0,
      expiryBuckets: ExpiryTierCountsModel.fromJson(
        json['expiryBuckets'] as Map<String, dynamic>? ?? const {},
      ),
      expiringBatches: (json['expiringBatches'] as List<dynamic>? ?? [])
          .map(
            (e) => TieredExpiryBatchModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      lowStockItems: (json['lowStockItems'] as List<dynamic>? ?? [])
          .map((e) => LowStockAlertModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      reorderSuggestions: (json['reorderSuggestions'] as List<dynamic>? ?? [])
          .map(
            (e) =>
                ReorderSuggestionItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      slowMovingMedicines: (json['slowMovingMedicines'] as List<dynamic>? ?? [])
          .map(
            (e) => SlowMovingItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      movementSummary: MovementSummaryModel.fromJson(
        json['movementSummary'] as Map<String, dynamic>? ?? const {},
      ),
    );
  }
}

class SupplierBreakdownItemModel {
  final int supplierId;
  final String supplierName;
  final int receiptCount;
  final double totalAmount;
  final double sharePct;

  const SupplierBreakdownItemModel({
    required this.supplierId,
    required this.supplierName,
    required this.receiptCount,
    required this.totalAmount,
    required this.sharePct,
  });

  factory SupplierBreakdownItemModel.fromJson(Map<String, dynamic> json) {
    return SupplierBreakdownItemModel(
      supplierId: (json['supplierId'] as num?)?.toInt() ?? 0,
      supplierName: json['supplierName']?.toString() ?? '',
      receiptCount: (json['receiptCount'] as num?)?.toInt() ?? 0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      sharePct: (json['sharePct'] as num?)?.toDouble() ?? 0,
    );
  }
}

class ImportPriceChangeItemModel {
  final int medicineId;
  final String medicineName;
  final double previousPrice;
  final double latestPrice;
  final double changePct;
  final DateTime latestDate;

  const ImportPriceChangeItemModel({
    required this.medicineId,
    required this.medicineName,
    required this.previousPrice,
    required this.latestPrice,
    required this.changePct,
    required this.latestDate,
  });

  factory ImportPriceChangeItemModel.fromJson(Map<String, dynamic> json) {
    return ImportPriceChangeItemModel(
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName']?.toString() ?? '',
      previousPrice: (json['previousPrice'] as num?)?.toDouble() ?? 0,
      latestPrice: (json['latestPrice'] as num?)?.toDouble() ?? 0,
      changePct: (json['changePct'] as num?)?.toDouble() ?? 0,
      latestDate: DateTime.tryParse(json['latestDate']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class ProcurementAnalyticsModel {
  final String fromDate;
  final String toDate;
  final double totalImportValue;
  final int confirmedReceipts;
  final int pendingReceipts;
  final List<SupplierBreakdownItemModel> supplierBreakdown;
  final List<ImportPriceChangeItemModel> priceChanges;

  const ProcurementAnalyticsModel({
    required this.fromDate,
    required this.toDate,
    required this.totalImportValue,
    required this.confirmedReceipts,
    required this.pendingReceipts,
    required this.supplierBreakdown,
    required this.priceChanges,
  });

  factory ProcurementAnalyticsModel.fromJson(Map<String, dynamic> json) {
    return ProcurementAnalyticsModel(
      fromDate: json['fromDate']?.toString() ?? '',
      toDate: json['toDate']?.toString() ?? '',
      totalImportValue: (json['totalImportValue'] as num?)?.toDouble() ?? 0,
      confirmedReceipts: (json['confirmedReceipts'] as num?)?.toInt() ?? 0,
      pendingReceipts: (json['pendingReceipts'] as num?)?.toInt() ?? 0,
      supplierBreakdown: (json['supplierBreakdown'] as List<dynamic>? ?? [])
          .map(
            (e) =>
                SupplierBreakdownItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      priceChanges: (json['priceChanges'] as List<dynamic>? ?? [])
          .map(
            (e) =>
                ImportPriceChangeItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class LoyaltyTopCustomerItemModel {
  final String id;
  final String phone;
  final String? fullName;
  final bool zaloLinked;
  final int totalPoints;

  const LoyaltyTopCustomerItemModel({
    required this.id,
    required this.phone,
    this.fullName,
    required this.zaloLinked,
    required this.totalPoints,
  });

  factory LoyaltyTopCustomerItemModel.fromJson(Map<String, dynamic> json) {
    return LoyaltyTopCustomerItemModel(
      id: json['id']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      fullName: json['fullName'] as String?,
      zaloLinked: json['zaloLinked'] as bool? ?? false,
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
    );
  }
}

class LoyaltyAnalyticsModel {
  final int totalCustomers;
  final int zaloLinkedCount;
  final double zaloLinkedRatePct;
  final int totalActivePoints;
  final List<LoyaltyTopCustomerItemModel> topCustomers;

  const LoyaltyAnalyticsModel({
    required this.totalCustomers,
    required this.zaloLinkedCount,
    required this.zaloLinkedRatePct,
    required this.totalActivePoints,
    required this.topCustomers,
  });

  factory LoyaltyAnalyticsModel.fromJson(Map<String, dynamic> json) {
    return LoyaltyAnalyticsModel(
      totalCustomers: (json['totalCustomers'] as num?)?.toInt() ?? 0,
      zaloLinkedCount: (json['zaloLinkedCount'] as num?)?.toInt() ?? 0,
      zaloLinkedRatePct: (json['zaloLinkedRatePct'] as num?)?.toDouble() ?? 0,
      totalActivePoints: (json['totalActivePoints'] as num?)?.toInt() ?? 0,
      topCustomers: (json['topCustomers'] as List<dynamic>? ?? [])
          .map(
            (e) =>
                LoyaltyTopCustomerItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class ProfitSeriesPointModel {
  final String label;
  final double revenue;
  final double cogs;
  final double grossProfit;
  final double importCost;
  final double netCashFlow;

  const ProfitSeriesPointModel({
    required this.label,
    required this.revenue,
    required this.cogs,
    required this.grossProfit,
    required this.importCost,
    required this.netCashFlow,
  });

  factory ProfitSeriesPointModel.fromJson(Map<String, dynamic> json) {
    return ProfitSeriesPointModel(
      label: json['label']?.toString() ?? '',
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
      cogs: (json['cogs'] as num?)?.toDouble() ?? 0,
      grossProfit: (json['grossProfit'] as num?)?.toDouble() ?? 0,
      importCost: (json['importCost'] as num?)?.toDouble() ?? 0,
      netCashFlow: (json['netCashFlow'] as num?)?.toDouble() ?? 0,
    );
  }
}

class MedicineProfitItemModel {
  final int medicineId;
  final String medicineName;
  final int soldQuantityBase;
  final double revenue;
  final double cogs;
  final double grossProfit;
  final double grossMarginPct;

  const MedicineProfitItemModel({
    required this.medicineId,
    required this.medicineName,
    required this.soldQuantityBase,
    required this.revenue,
    required this.cogs,
    required this.grossProfit,
    required this.grossMarginPct,
  });

  factory MedicineProfitItemModel.fromJson(Map<String, dynamic> json) {
    return MedicineProfitItemModel(
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName']?.toString() ?? '',
      soldQuantityBase: (json['soldQuantityBase'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
      cogs: (json['cogs'] as num?)?.toDouble() ?? 0,
      grossProfit: (json['grossProfit'] as num?)?.toDouble() ?? 0,
      grossMarginPct: (json['grossMarginPct'] as num?)?.toDouble() ?? 0,
    );
  }
}

class CategoryProfitItemModel {
  final String categoryName;
  final double revenue;
  final double cogs;
  final double grossProfit;
  final double grossMarginPct;

  const CategoryProfitItemModel({
    required this.categoryName,
    required this.revenue,
    required this.cogs,
    required this.grossProfit,
    required this.grossMarginPct,
  });

  factory CategoryProfitItemModel.fromJson(Map<String, dynamic> json) {
    return CategoryProfitItemModel(
      categoryName: json['categoryName']?.toString() ?? '',
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
      cogs: (json['cogs'] as num?)?.toDouble() ?? 0,
      grossProfit: (json['grossProfit'] as num?)?.toDouble() ?? 0,
      grossMarginPct: (json['grossMarginPct'] as num?)?.toDouble() ?? 0,
    );
  }
}

class BelowCostSaleItemModel {
  final int saleId;
  final int medicineId;
  final String medicineName;
  final String? unitName;
  final double effectiveUnitPrice;
  final double unitCost;
  final int quantityBase;
  final double lossAmount;
  final DateTime? createdAt;

  const BelowCostSaleItemModel({
    required this.saleId,
    required this.medicineId,
    required this.medicineName,
    this.unitName,
    required this.effectiveUnitPrice,
    required this.unitCost,
    required this.quantityBase,
    required this.lossAmount,
    this.createdAt,
  });

  factory BelowCostSaleItemModel.fromJson(Map<String, dynamic> json) {
    return BelowCostSaleItemModel(
      saleId: (json['saleId'] as num?)?.toInt() ?? 0,
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName']?.toString() ?? '',
      unitName: json['unitName'] as String?,
      effectiveUnitPrice: (json['effectiveUnitPrice'] as num?)?.toDouble() ?? 0,
      unitCost: (json['unitCost'] as num?)?.toDouble() ?? 0,
      quantityBase: (json['quantityBase'] as num?)?.toInt() ?? 0,
      lossAmount: (json['lossAmount'] as num?)?.toDouble() ?? 0,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

class ProfitAnalyticsModel {
  final String fromDate;
  final String toDate;
  final int periodDays;
  final double netRevenue;
  final double cogs;
  final double grossProfit;
  final double grossMarginPct;
  final double previousGrossProfit;
  final double? grossProfitGrowthPct;
  final double inventoryValue;
  final double availableInventoryValue;
  final double expiringInventoryValue;
  final double expiredInventoryValue;
  final double recallLossValue;
  final double profitAfterRecallLoss;
  final double paidRevenue;
  final double totalImportSpend;
  final double netCashFlow;
  final int estimatedCostLinesCount;
  final List<ProfitSeriesPointModel> dailySeries;
  final List<MedicineProfitItemModel> topProfitMedicines;
  final List<MedicineProfitItemModel> topMarginMedicines;
  final List<CategoryProfitItemModel> categoryProfit;
  final List<BelowCostSaleItemModel> belowCostItems;

  const ProfitAnalyticsModel({
    required this.fromDate,
    required this.toDate,
    required this.periodDays,
    required this.netRevenue,
    required this.cogs,
    required this.grossProfit,
    required this.grossMarginPct,
    required this.previousGrossProfit,
    this.grossProfitGrowthPct,
    required this.inventoryValue,
    required this.availableInventoryValue,
    required this.expiringInventoryValue,
    required this.expiredInventoryValue,
    required this.recallLossValue,
    required this.profitAfterRecallLoss,
    required this.paidRevenue,
    required this.totalImportSpend,
    required this.netCashFlow,
    required this.estimatedCostLinesCount,
    required this.dailySeries,
    required this.topProfitMedicines,
    required this.topMarginMedicines,
    required this.categoryProfit,
    required this.belowCostItems,
  });

  factory ProfitAnalyticsModel.fromJson(Map<String, dynamic> json) {
    return ProfitAnalyticsModel(
      fromDate: json['fromDate']?.toString() ?? '',
      toDate: json['toDate']?.toString() ?? '',
      periodDays: (json['periodDays'] as num?)?.toInt() ?? 0,
      netRevenue: (json['netRevenue'] as num?)?.toDouble() ?? 0,
      cogs: (json['cogs'] as num?)?.toDouble() ?? 0,
      grossProfit: (json['grossProfit'] as num?)?.toDouble() ?? 0,
      grossMarginPct: (json['grossMarginPct'] as num?)?.toDouble() ?? 0,
      previousGrossProfit:
          (json['previousGrossProfit'] as num?)?.toDouble() ?? 0,
      grossProfitGrowthPct: (json['grossProfitGrowthPct'] as num?)?.toDouble(),
      inventoryValue: (json['inventoryValue'] as num?)?.toDouble() ?? 0,
      availableInventoryValue:
          (json['availableInventoryValue'] as num?)?.toDouble() ?? 0,
      expiringInventoryValue:
          (json['expiringInventoryValue'] as num?)?.toDouble() ?? 0,
      expiredInventoryValue:
          (json['expiredInventoryValue'] as num?)?.toDouble() ?? 0,
      recallLossValue: (json['recallLossValue'] as num?)?.toDouble() ?? 0,
      profitAfterRecallLoss:
          (json['profitAfterRecallLoss'] as num?)?.toDouble() ?? 0,
      paidRevenue: (json['paidRevenue'] as num?)?.toDouble() ?? 0,
      totalImportSpend: (json['totalImportSpend'] as num?)?.toDouble() ?? 0,
      netCashFlow: (json['netCashFlow'] as num?)?.toDouble() ?? 0,
      estimatedCostLinesCount:
          (json['estimatedCostLinesCount'] as num?)?.toInt() ?? 0,
      dailySeries: (json['dailySeries'] as List<dynamic>? ?? [])
          .map(
            (e) => ProfitSeriesPointModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      topProfitMedicines: (json['topProfitMedicines'] as List<dynamic>? ?? [])
          .map(
            (e) => MedicineProfitItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      topMarginMedicines: (json['topMarginMedicines'] as List<dynamic>? ?? [])
          .map(
            (e) => MedicineProfitItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      categoryProfit: (json['categoryProfit'] as List<dynamic>? ?? [])
          .map(
            (e) => CategoryProfitItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      belowCostItems: (json['belowCostItems'] as List<dynamic>? ?? [])
          .map(
            (e) => BelowCostSaleItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}
