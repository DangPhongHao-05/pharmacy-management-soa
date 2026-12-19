import 'package:flutter/foundation.dart';
import '../../../data/repositories/reporting_repository.dart';
import '../../../models/report_model.dart';

class ReportsViewModel extends ChangeNotifier {
  final ReportingRepository _repository;

  ReportSummaryModel? _summary;
  int _days = 7;
  bool _completedOnly = false;
  bool _isLoading = false;
  String? _errorMessage;

  ReportsViewModel(this._repository);

  ReportSummaryModel? get summary => _summary;
  int get days => _days;
  bool get completedOnly => _completedOnly;
  bool get isLoading => _isLoading;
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
      );
    } catch (e) {
      _errorMessage = 'Không thể tổng hợp báo cáo: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
