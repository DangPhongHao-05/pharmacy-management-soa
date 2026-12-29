import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/user_session_model.dart';
import '../repositories/auth_repository.dart';
import '../utils/role_utils.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository;

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  String? _pendingChallengeToken;
  String? _pendingMaskedEmail;
  String? _pendingUsername;

  AuthViewModel(this._repository) {
    _currentUser = _repository.getSavedUser();
  }

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get requiresTwoFactor => _pendingChallengeToken != null;
  String? get pendingMaskedEmail => _pendingMaskedEmail;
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
    _pendingChallengeToken = null;
    _pendingMaskedEmail = null;
    _pendingUsername = null;
    notifyListeners();
    try {
      final result = await _repository.signIn(
        username: username.trim(),
        password: password,
      );
      if (result.requiresTwoFactor && result.challengeToken != null) {
        _pendingChallengeToken = result.challengeToken;
        _pendingMaskedEmail = result.maskedEmail;
        _pendingUsername = username.trim();
        return false;
      }
      _currentUser = result.user;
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

  Future<bool> verifyTwoFactorSignIn(String code) async {
    final challengeToken = _pendingChallengeToken;
    if (challengeToken == null) {
      _errorMessage = 'Phiên xác thực 2 yếu tố không hợp lệ';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _currentUser = await _repository.verifyTwoFactorSignIn(
        challengeToken: challengeToken,
        code: code.trim(),
        fallbackUsername: _pendingUsername ?? 'user',
      );
      _pendingChallengeToken = null;
      _pendingMaskedEmail = null;
      _pendingUsername = null;
      return true;
    } catch (e) {
      _errorMessage = _extractError(
        e,
        'Mã xác thực 2 yếu tố không hợp lệ hoặc đã hết hạn',
      );
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> resendTwoFactorSignIn() async {
    final challengeToken = _pendingChallengeToken;
    if (challengeToken == null) {
      return 'Phiên xác thực 2 yếu tố không hợp lệ';
    }
    try {
      final result = await _repository.resendTwoFactorSignIn(
        challengeToken: challengeToken,
      );
      _pendingChallengeToken = result.challengeToken;
      if (result.maskedEmail != null) {
        _pendingMaskedEmail = result.maskedEmail;
      }
      notifyListeners();
      return null;
    } catch (e) {
      return _extractError(e, 'Không thể gửi lại mã xác thực 2 yếu tố');
    }
  }

  void cancelTwoFactor() {
    _pendingChallengeToken = null;
    _pendingMaskedEmail = null;
    _pendingUsername = null;
    _errorMessage = null;
    notifyListeners();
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

  Future<String?> updateTwoFactor(bool enabled) async {
    try {
      _currentUser = await _repository.updateTwoFactor(enabled);
      notifyListeners();
      return null;
    } catch (e) {
      return _extractError(e, 'Cập nhật xác thực 2 yếu tố thất bại');
    }
  }

  Future<String?> sendEnableTwoFactorCode() async {
    try {
      await _repository.sendEnableTwoFactorCode();
      return null;
    } catch (e) {
      return _extractError(e, 'Gửi mã xác nhận bật 2FA thất bại');
    }
  }

  Future<String?> confirmEnableTwoFactor(String code) async {
    try {
      _currentUser = await _repository.confirmEnableTwoFactor(code);
      notifyListeners();
      return null;
    } catch (e) {
      return _extractError(e, 'Xác nhận bật 2FA thất bại');
    }
  }

  Future<String?> sendDisableTwoFactorCode() async {
    try {
      await _repository.sendDisableTwoFactorCode();
      return null;
    } catch (e) {
      return _extractError(e, 'Gửi mã xác nhận tắt 2FA thất bại');
    }
  }

  Future<String?> confirmDisableTwoFactor(String code) async {
    try {
      _currentUser = await _repository.confirmDisableTwoFactor(code);
      notifyListeners();
      return null;
    } catch (e) {
      return _extractError(e, 'Xác nhận tắt 2FA thất bại');
    }
  }

  Future<Map<String, dynamic>?> getInstanceInfo() async {
    try {
      return await _repository.getInstanceInfo();
    } catch (_) {
      return null;
    }
  }

  Future<List<UserSessionModel>> getSessions() => _repository.getSessions();

  Future<String?> revokeSession(String sessionId) async {
    try {
      await _repository.revokeSession(sessionId);
      return null;
    } catch (e) {
      return _extractError(e, 'Không thể thu hồi phiên đăng nhập');
    }
  }

  Future<(int?, String?)> revokeOtherSessions() async {
    try {
      final count = await _repository.revokeOtherSessions();
      return (count, null);
    } catch (e) {
      return (null, _extractError(e, 'Không thể đăng xuất các thiết bị khác'));
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    _currentUser = null;
    notifyListeners();
  }
}
