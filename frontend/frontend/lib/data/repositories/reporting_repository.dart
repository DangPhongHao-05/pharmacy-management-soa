import '../../models/report_analytics_model.dart';
import '../../models/report_model.dart';
import '../../models/sale_model.dart';
import '../datasources/reporting_remote_datasource.dart';
import 'core_repository.dart';
import 'sales_repository.dart';

class ReportingRepository {
  final ReportingRemoteDatasource _remote;
  final CoreRepository _coreRepository;
  final SalesRepository _salesRepository;

  ReportingRepository(
    this._remote,
    this._coreRepository,
    this._salesRepository,
  );

  Future<ReportSummaryModel> getSummary({
    int days = 7,
    bool completedOnly = false,
    int topLimit = 5,
    int topDays = 30,
    int expiringDays = 90,
    int lowStockThreshold = 50,
  }) async {
    try {
      final results = await Future.wait([
        _remote.getSummary(
          expiringDays: expiringDays,
          lowStockThreshold: lowStockThreshold,
          completedOnly: completedOnly,
        ),
        _remote.getRevenueSeries(
          days: days,
          completedOnly: completedOnly,
        ),
        _remote.getTopMedicines(
          limit: topLimit,
          days: topDays,
          completedOnly: completedOnly,
        ),
      ]);

      final summary = results[0] as Map<String, dynamic>;
      final revRaw = results[1] as List<dynamic>;
      final topRaw = results[2] as List<dynamic>;

      return ReportSummaryModel(
        todayRevenue: (summary['todayRevenue'] as num?)?.toDouble() ?? 0,
        monthRevenue: (summary['monthRevenue'] as num?)?.toDouble() ?? 0,
        todayOrders: (summary['todayOrders'] as num?)?.toInt() ?? 0,
        totalMedicines: (summary['totalMedicines'] as num?)?.toInt() ?? 0,
        expiringSoonCount: (summary['expiringSoonCount'] as num?)?.toInt() ?? 0,
        lowStockCount: (summary['lowStockCount'] as num?)?.toInt() ?? 0,
        revenuePoints: revRaw
            .map(
              (e) => RevenuePointModel(
                label: e['label'] as String? ?? '',
                revenue: (e['revenue'] as num?)?.toDouble() ?? 0,
                importCost: (e['importCost'] as num?)?.toDouble() ?? 0,
              ),
            )
            .toList(),
        topMedicines: topRaw
            .map(
              (e) => TopMedicineModel(
                medicineName: e['medicineName'] as String? ?? '',
                soldQuantity: (e['soldQuantity'] as num?)?.toInt() ?? 0,
                revenue: (e['revenue'] as num?)?.toDouble() ?? 0,
              ),
            )
            .toList(),
      );
    } catch (_) {
      // Aggregate live data from Core Service and Sales Service when Reporting Service is unreachable
      final now = DateTime.now();
      final stocks = await _coreRepository.getStocks();
      final expiring =
          await _coreRepository.getExpiringAlerts(days: expiringDays);
      final lowStock =
          await _coreRepository.getLowStockAlerts(threshold: lowStockThreshold);
      final sales = await _salesRepository.listSales(limit: 100);
      final imports = await _coreRepository.getImportReceipts();

      bool isCounted(SaleModel s) {
        if (s.status == 'CANCELLED') return false;
        if (completedOnly && s.status != 'COMPLETED') return false;
        return true;
      }

      double todayRevenue = 0;
      double monthRevenue = 0;
      int todayOrders = 0;

      for (final s in sales) {
        if (!isCounted(s)) continue;
        if (s.createdAt.year == now.year && s.createdAt.month == now.month) {
          monthRevenue += s.totalPrice;
          if (s.createdAt.day == now.day) {
            todayRevenue += s.totalPrice;
            todayOrders++;
          }
        }
      }

      final points = <RevenuePointModel>[];
      for (int i = days - 1; i >= 0; i--) {
        final day = now.subtract(Duration(days: i));
        final dayRev = sales
            .where(
              (s) =>
                  isCounted(s) &&
                  s.createdAt.year == day.year &&
                  s.createdAt.month == day.month &&
                  s.createdAt.day == day.day,
            )
            .fold<double>(0, (sum, s) => sum + s.totalPrice);
        final dayImp = imports
            .where(
              (r) =>
                  r.status == 'CONFIRMED' &&
                  r.createdAt.year == day.year &&
                  r.createdAt.month == day.month &&
                  r.createdAt.day == day.day,
            )
            .fold<double>(0, (sum, r) => sum + r.totalAmount);
        points.add(
          RevenuePointModel(
            label: '${day.day}/${day.month}',
            revenue: dayRev,
            importCost: dayImp,
          ),
        );
      }

      final topMap = <String, _MedicineAgg>{};
      for (final SaleModel s in sales.where(isCounted)) {
        for (final d in s.details) {
          final name = d.medicineName ?? 'Thuốc #${d.medicineId}';
          final current = topMap[name] ?? const _MedicineAgg(0, 0);
          topMap[name] = _MedicineAgg(
            current.qty + d.quantityBase,
            current.rev + d.lineTotal,
          );
        }
      }
      final topList = topMap.entries
          .map(
            (e) => TopMedicineModel(
              medicineName: e.key,
              soldQuantity: e.value.qty,
              revenue: e.value.rev,
            ),
          )
          .toList()
        ..sort((a, b) => b.revenue.compareTo(a.revenue));

      return ReportSummaryModel(
        todayRevenue: todayRevenue,
        monthRevenue: monthRevenue,
        todayOrders: todayOrders,
        totalMedicines: stocks.length,
        expiringSoonCount: expiring.length,
        lowStockCount: lowStock.length,
        revenuePoints: points,
        topMedicines: topList.take(topLimit).toList(),
      );
    }
  }
  Future<Map<String, dynamic>> getHealth() => _remote.getHealth();

  Future<List<RevenuePointModel>> getRevenueSeries({
    int days = 7,
    bool completedOnly = false,
  }) async {
    final revRaw = await _remote.getRevenueSeries(
      days: days,
      completedOnly: completedOnly,
    );
    return revRaw
        .map(
          (e) => RevenuePointModel(
            label: e['label'] as String? ?? '',
            revenue: (e['revenue'] as num?)?.toDouble() ?? 0,
            importCost: (e['importCost'] as num?)?.toDouble() ?? 0,
          ),
        )
        .toList();
  }

  Future<SalesAnalyticsModel> getSalesAnalytics({
    int? days,
    String? fromDate,
    String? toDate,
    bool completedOnly = false,
  }) async {
    final res = await _remote.getSalesAnalytics(
      days: days,
      fromDate: fromDate,
      toDate: toDate,
      completedOnly: completedOnly,
    );
    return SalesAnalyticsModel.fromJson(res);
  }

  Future<InventoryAnalyticsModel> getInventoryAnalytics({
    int expiringDays = 90,
    int lowStockThreshold = 50,
    int salesWindowDays = 30,
  }) async {
    final res = await _remote.getInventoryAnalytics(
      expiringDays: expiringDays,
      lowStockThreshold: lowStockThreshold,
      salesWindowDays: salesWindowDays,
    );
    return InventoryAnalyticsModel.fromJson(res);
  }

  Future<ProcurementAnalyticsModel> getProcurementAnalytics({
    int? days,
    String? fromDate,
    String? toDate,
  }) async {
    final res = await _remote.getProcurementAnalytics(
      days: days,
      fromDate: fromDate,
      toDate: toDate,
    );
    return ProcurementAnalyticsModel.fromJson(res);
  }

  Future<LoyaltyAnalyticsModel> getLoyaltyAnalytics() async {
    final res = await _remote.getLoyaltyAnalytics();
    return LoyaltyAnalyticsModel.fromJson(res);
  }

  Future<ProfitAnalyticsModel> getProfitAnalytics({
    int? days,
    String? fromDate,
    String? toDate,
    bool completedOnly = false,
    int expiringDays = 90,
  }) async {
    final res = await _remote.getProfitAnalytics(
      days: days,
      fromDate: fromDate,
      toDate: toDate,
      completedOnly: completedOnly,
      expiringDays: expiringDays,
    );
    return ProfitAnalyticsModel.fromJson(res);
  }

  Future<InventoryReportModel> getInventoryReport({
    int expiringDays = 90,
    int lowStockThreshold = 50,
  }) async {
    try {
      final res = await _remote.getInventoryReport(
        expiringDays: expiringDays,
        lowStockThreshold: lowStockThreshold,
      );
      return InventoryReportModel.fromJson(res);
    } catch (_) {
      final results = await Future.wait([
        _coreRepository.getStocks(),
        _coreRepository.getExpiringAlerts(days: expiringDays),
        _coreRepository.getLowStockAlerts(threshold: lowStockThreshold),
      ]);
      final stocks = results[0] as List<dynamic>;
      final expiring = results[1] as List<dynamic>;
      final lowStock = results[2] as List<dynamic>;
      return InventoryReportModel(
        totalMedicines: stocks.length,
        expiringSoonCount: expiring.length,
        lowStockCount: lowStock.length,
        expiringBatches: expiring.cast(),
        lowStockItems: lowStock.cast(),
      );
    }
  }
}

class _MedicineAgg {
  final int qty;
  final double rev;
  const _MedicineAgg(this.qty, this.rev);
}
