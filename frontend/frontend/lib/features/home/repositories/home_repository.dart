import '../../../data/repositories/core_repository.dart';
import '../../../data/repositories/reporting_repository.dart';
import '../../../data/repositories/sales_repository.dart';
import '../models/home_dashboard_model.dart';

class HomeRepository {
  final CoreRepository _coreRepository;
  final SalesRepository _salesRepository;
  final ReportingRepository _reportingRepository;

  HomeRepository(
    this._coreRepository,
    this._salesRepository,
    this._reportingRepository,
  );

  Future<HomeDashboardModel> loadDashboard() async {
    final results = await Future.wait([
      _reportingRepository.getSummary(),
      _coreRepository.getExpiringAlerts(days: 60),
      _coreRepository.getLowStockAlerts(threshold: 50),
      _salesRepository.listSales(limit: 5),
    ]);

    return HomeDashboardModel(
      summary: results[0] as dynamic,
      expiringAlerts: results[1] as dynamic,
      lowStockAlerts: results[2] as dynamic,
      recentSales: results[3] as dynamic,
    );
  }
}
