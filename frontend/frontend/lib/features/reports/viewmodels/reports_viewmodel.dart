import 'package:flutter/foundation.dart';
import '../../../data/repositories/reporting_repository.dart';
import '../../../models/report_model.dart';

class ReportsViewModel extends ChangeNotifier {
  final ReportingRepository _repository;

  ReportSummaryModel? _summary;
  bool _isLoading = false;
  String? _errorMessage;

  ReportsViewModel(this._repository);

  ReportSummaryModel? get summary => _summary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadReports() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _summary = await _repository.getSummary();
    } catch (e) {
      _errorMessage = 'Không thể tổng hợp báo cáo: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
