import 'package:flutter/foundation.dart';
import '../../../data/repositories/core_repository.dart';
import '../../../models/report_model.dart';

class EmployeesViewModel extends ChangeNotifier {
  final CoreRepository _coreRepository;

  List<EmployeeModel> _employees = [];
  bool _isLoading = false;
  String? _errorMessage;

  EmployeesViewModel(this._coreRepository);

  List<EmployeeModel> get employees => _employees;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadEmployees() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _employees = await _coreRepository.getEmployees();
    } catch (e) {
      _errorMessage = 'API nhân viên (/api/employees) chưa sẵn sàng: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
