import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../utils/role_utils.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository;

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  AuthViewModel(this._repository) {
    _currentUser = _repository.getSavedUser();
  }

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isManager => isManagerRole(_currentUser?.role);
  bool get isAdmin =>
      isManager || normalizeRole(_currentUser?.role) == 'ADMIN';

  String _extractError(Object e, String fallback) {
    if (e is DioException) {
      if (e.response?.data is Map) {
        return e.response?.data['message']?.toString() ?? fallback;
      }
      return fallback;
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  Future<bool> signIn(String username, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await _repository.signIn(
        username: username.trim(),
        password: password,
      );
      return true;
    } catch (e) {
      _errorMessage = _extractError(
        e,
        'Không thể kết nối API Gateway (port 8000)',
      );
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signUp(
    String username,
    String password, {
    String? displayName,
    String? email,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.signUp(
        username: username.trim(),
        password: password,
        displayName: displayName,
        email: email,
      );
      return true;
    } catch (e) {
      _errorMessage = _extractError(e, 'Không thể kết nối Auth Service');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchCurrentUser() async {
    if (!isAuthenticated) return;
    try {
      _currentUser = await _repository.fetchCurrentUser();
      notifyListeners();
    } catch (_) {
      // Keep cached user when offline
    }
  }

  Future<String?> updateProfile({String? displayName, String? email}) async {
    try {
      _currentUser = await _repository.updateProfile(
        displayName: displayName,
        email: email,
      );
      notifyListeners();
      return null;
    } catch (e) {
      return _extractError(e, 'Cập nhật hồ sơ thất bại');
    }
  }

  Future<String?> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      await _repository.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
      return null;
    } catch (e) {
      return _extractError(e, 'Đổi mật khẩu thất bại');
    }
  }

  Future<String?> sendEmailVerification({String? email}) async {
    try {
      await _repository.sendEmailVerification(email: email);
      return null;
    } catch (e) {
      return _extractError(e, 'Gửi mã xác thực thất bại');
    }
  }

  Future<String?> verifyEmail(String code) async {
    try {
      _currentUser = await _repository.verifyEmail(code);
      notifyListeners();
      return null;
    } catch (e) {
      return _extractError(e, 'Xác thực email thất bại');
    }
  }

  Future<Map<String, dynamic>?> getInstanceInfo() async {
    try {
      return await _repository.getInstanceInfo();
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    _currentUser = null;
    notifyListeners();
  }
}
