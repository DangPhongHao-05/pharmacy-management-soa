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

  Future<ReportSummaryModel> getSummary() async {
    try {
      final summary = await _remote.getSummary();
      final revRaw = await _remote.getRevenueSeries();
      final topRaw = await _remote.getTopMedicines();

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
      // Aggregate live data from Core Service and Sales Service when Reporting Service is not deployed
      final now = DateTime.now();
      final stocks = await _coreRepository.getStocks();
      final expiring = await _coreRepository.getExpiringAlerts(days: 90);
      final lowStock = await _coreRepository.getLowStockAlerts(threshold: 50);
      final sales = await _salesRepository.listSales(limit: 100);
      final imports = await _coreRepository.getImportReceipts();

      double todayRevenue = 0;
      double monthRevenue = 0;
      int todayOrders = 0;

      for (final s in sales) {
        if (s.status == 'CANCELLED') continue;
        if (s.createdAt.year == now.year && s.createdAt.month == now.month) {
          monthRevenue += s.totalPrice;
          if (s.createdAt.day == now.day) {
            todayRevenue += s.totalPrice;
            todayOrders++;
          }
        }
      }

      // Build last 7 days series from real sales & imports
      final points = <RevenuePointModel>[];
      for (int i = 6; i >= 0; i--) {
        final day = now.subtract(Duration(days: i));
        final dayRev = sales
            .where(
              (s) =>
                  s.status != 'CANCELLED' &&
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
      for (final SaleModel s in sales.where((s) => s.status != 'CANCELLED')) {
        for (final d in s.details) {
          final name = d.medicineName ?? 'Thuốc #${d.medicineId}';
          final current = topMap[name] ?? _MedicineAgg(0, 0);
          topMap[name] = _MedicineAgg(
            current.qty + d.quantityBase,
            current.rev + d.lineTotal,
          );
        }
      }
      final topList =
          topMap.entries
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
        topMedicines: topList.take(5).toList(),
      );
    }
  }
}

class _MedicineAgg {
  final int qty;
  final double rev;
  const _MedicineAgg(this.qty, this.rev);
}
