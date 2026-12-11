import '../../../models/inventory_alert_model.dart';
import '../../../models/report_model.dart';
import '../../../models/sale_model.dart';

class HomeDashboardModel {
  final ReportSummaryModel summary;
  final List<ExpiryAlertBatchModel> expiringAlerts;
  final List<LowStockAlertModel> lowStockAlerts;
  final List<SaleModel> recentSales;

  const HomeDashboardModel({
    required this.summary,
    required this.expiringAlerts,
    required this.lowStockAlerts,
    required this.recentSales,
  });
}
