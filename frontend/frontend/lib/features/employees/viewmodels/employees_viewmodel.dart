import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../models/report_model.dart';
import '../../auth/repositories/auth_repository.dart';

class EmployeesViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  List<EmployeeModel> _employees = [];
  String? _selectedRole;
  String? _selectedStatus;
  int? _busyUserId;
  bool _isLoading = false;
  String? _errorMessage;

  EmployeesViewModel(this._authRepository);

  List<EmployeeModel> get employees => _employees;
  String? get selectedRole => _selectedRole;
  String? get selectedStatus => _selectedStatus;
  int? get busyUserId => _busyUserId;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadEmployees({
    String? role,
    String? status,
    bool clearRole = false,
    bool clearStatus = false,
  }) async {
    if (clearRole) {
      _selectedRole = null;
    } else if (role != null) {
      _selectedRole = role;
    }
    if (clearStatus) {
      _selectedStatus = null;
    } else if (status != null) {
      _selectedStatus = status;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _employees = await _authRepository.getUsers(
        role: _selectedRole,
        status: _selectedStatus,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        _errorMessage =
            'Chỉ tài khoản Quản lý (MANAGER) mới có quyền xem danh sách nhân viên.';
      } else if (e.response?.statusCode == 401) {
        _errorMessage = 'Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.';
      } else {
        final msg = e.response?.data is Map
            ? e.response?.data['message']?.toString()
            : null;
        _errorMessage = msg ?? 'Không thể tải danh sách nhân viên từ Auth Service.';
      }
    } catch (e) {
      _errorMessage = 'Không thể tải danh sách nhân viên: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> toggleLockUser(EmployeeModel employee) async {
    _busyUserId = employee.id;
    notifyListeners();
    try {
      final updated = employee.isActive
          ? await _authRepository.lockUser(employee.id)
          : await _authRepository.unlockUser(employee.id);
      final idx = _employees.indexWhere((e) => e.id == employee.id);
      if (idx != -1) {
        _employees = List.of(_employees)..[idx] = updated;
      }
      return null;
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? e.response?.data['message']?.toString()
          : null;
      return msg ?? 'Không thể cập nhật trạng thái tài khoản.';
    } catch (e) {
      return 'Không thể cập nhật trạng thái tài khoản: $e';
    } finally {
      _busyUserId = null;
      notifyListeners();
    }
  }
}
