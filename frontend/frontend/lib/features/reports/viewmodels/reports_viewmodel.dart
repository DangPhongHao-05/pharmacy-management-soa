import 'package:flutter/foundation.dart';
import '../../../data/repositories/reporting_repository.dart';
import '../../../models/report_model.dart';

class ReportsViewModel extends ChangeNotifier {
  final ReportingRepository _repository;

  ReportSummaryModel? _summary;
  InventoryReportModel? _inventoryReport;
  int _days = 7;
  bool _completedOnly = false;
  int _expiringDays = 90;
  int _lowStockThreshold = 50;
  bool _isLoading = false;
  bool _isInventoryLoading = false;
  String? _errorMessage;

  ReportsViewModel(this._repository);

  ReportSummaryModel? get summary => _summary;
  InventoryReportModel? get inventoryReport => _inventoryReport;
  int get days => _days;
  bool get completedOnly => _completedOnly;
  int get expiringDays => _expiringDays;
  int get lowStockThreshold => _lowStockThreshold;
  bool get isLoading => _isLoading;
  bool get isInventoryLoading => _isInventoryLoading;
  String? get errorMessage => _errorMessage;

  Future<void> setDays(int days) async {
    if (_days == days) return;
    _days = days;
    await loadReports();
  }

  Future<void> setCompletedOnly(bool value) async {
    if (_completedOnly == value) return;
    _completedOnly = value;
    await loadReports();
  }

  Future<void> loadReports() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _summary = await _repository.getSummary(
        days: _days,
        completedOnly: _completedOnly,
        expiringDays: _expiringDays,
        lowStockThreshold: _lowStockThreshold,
      );
    } catch (e) {
      _errorMessage = 'Không thể tổng hợp báo cáo: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadInventoryReport({
    int? expiringDays,
    int? lowStockThreshold,
  }) async {
    if (expiringDays != null) _expiringDays = expiringDays;
    if (lowStockThreshold != null) _lowStockThreshold = lowStockThreshold;
    _isInventoryLoading = true;
    notifyListeners();
    try {
      _inventoryReport = await _repository.getInventoryReport(
        expiringDays: _expiringDays,
        lowStockThreshold: _lowStockThreshold,
      );
    } catch (e) {
      _errorMessage = 'Không thể tải báo cáo tồn kho: $e';
    } finally {
      _isInventoryLoading = false;
      notifyListeners();
    }
  }

  Future<bool> checkHealth() async {
    try {
      final res = await _repository.getHealth();
      return res['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }
}
