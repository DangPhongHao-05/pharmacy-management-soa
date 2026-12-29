import 'dart:convert';
import '../../../core/services/storage_service.dart';
import '../../../models/report_model.dart';
import '../models/user_model.dart';
import '../models/user_session_model.dart';
import '../services/auth_service.dart';

class SignInResult {
  final UserModel? user;
  final bool requiresTwoFactor;
  final String? challengeToken;
  final String? maskedEmail;

  const SignInResult({
    this.user,
    this.requiresTwoFactor = false,
    this.challengeToken,
    this.maskedEmail,
  });
}

class AuthRepository {
  final AuthService _authService;
  final StorageService _storageService;

  AuthRepository(this._authService, this._storageService);

  Future<SignInResult> signIn({
    required String username,
    required String password,
  }) async {
    final res = await _authService.signIn(
      username: username,
      password: password,
    );
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception(res['message'] ?? 'Đăng nhập thất bại');
    }

    if (data['requires_two_factor'] == true &&
        data['challenge_token'] != null) {
      return SignInResult(
        requiresTwoFactor: true,
        challengeToken: data['challenge_token'] as String,
        maskedEmail: data['masked_email'] as String?,
      );
    }

    if (data['access_token'] == null) {
      throw Exception(res['message'] ?? 'Đăng nhập thất bại');
    }

    final user = await _completeSignIn(
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String?,
      fallbackUsername: username,
    );
    return SignInResult(user: user);
  }

  Future<UserModel> verifyTwoFactorSignIn({
    required String challengeToken,
    required String code,
    String fallbackUsername = 'user',
  }) async {
    final res = await _authService.verifyTwoFactorSignIn(
      challengeToken: challengeToken,
      code: code,
    );
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null || data['access_token'] == null) {
      throw Exception(res['message'] ?? 'Xác thực 2 yếu tố thất bại');
    }

    return _completeSignIn(
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String?,
      fallbackUsername: fallbackUsername,
    );
  }

  Future<SignInResult> resendTwoFactorSignIn({
    required String challengeToken,
  }) async {
    final res = await _authService.resendTwoFactorSignIn(
      challengeToken: challengeToken,
    );
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null || data['challenge_token'] == null) {
      throw Exception(res['message'] ?? 'Gửi lại mã xác thực thất bại');
    }

    return SignInResult(
      requiresTwoFactor: true,
      challengeToken: data['challenge_token'] as String,
      maskedEmail: data['masked_email'] as String?,
    );
  }

  Future<UserModel> _completeSignIn({
    required String accessToken,
    String? refreshToken,
    required String fallbackUsername,
  }) async {
    await _storageService.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );

    UserModel user = _decodeUserFromJwt(
      accessToken,
      fallbackUsername: fallbackUsername,
    );
    await _storageService.saveUserJson(user.toJson());

    try {
      user = await fetchCurrentUser();
    } catch (_) {
      // Fall back to decoded JWT user if /api/auth/user is unavailable
    }
    return user;
  }

  Future<void> signUp({
    required String username,
    required String password,
    String? displayName,
    String? email,
  }) async {
    final res = await _authService.signUp(
      username: username,
      password: password,
      displayName: displayName,
      email: email,
    );
    if (res['success'] != true) {
      throw Exception(res['message'] ?? 'Đăng ký thất bại');
    }
  }

  Future<UserModel> fetchCurrentUser() async {
    final res = await _authService.getCurrentUser();
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception(res['message'] ?? 'Không tải được hồ sơ người dùng');
    }
    final user = UserModel.fromJson(data);
    await _storageService.saveUserJson(user.toJson());
    return user;
  }

  Future<UserModel> updateProfile({
    String? displayName,
    String? email,
  }) async {
    final res = await _authService.updateProfile(
      displayName: displayName,
      email: email,
    );
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception(res['message'] ?? 'Cập nhật hồ sơ thất bại');
    }
    final user = UserModel.fromJson(data);
    await _storageService.saveUserJson(user.toJson());
    return user;
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final res = await _authService.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
    );
    if (res['success'] == false) {
      throw Exception(res['message'] ?? 'Đổi mật khẩu thất bại');
    }
  }

  Future<void> sendEmailVerification({String? email}) async {
    final res = await _authService.sendEmailVerification(email: email);
    if (res['success'] == false) {
      throw Exception(res['message'] ?? 'Gửi mã xác thực thất bại');
    }
  }

  Future<UserModel> verifyEmail(String code) async {
    final res = await _authService.verifyEmail(code);
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception(res['message'] ?? 'Xác thực email thất bại');
    }
    final user = UserModel.fromJson(data);
    await _storageService.saveUserJson(user.toJson());
    return user;
  }

  Future<UserModel> updateTwoFactor(bool enabled) async {
    final res = await _authService.updateTwoFactor(enabled);
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception(
        res['message'] ?? 'Cập nhật xác thực 2 yếu tố thất bại',
      );
    }
    final user = UserModel.fromJson(data);
    await _storageService.saveUserJson(user.toJson());
    return user;
  }

  Future<void> sendEnableTwoFactorCode() async {
    final res = await _authService.sendEnableTwoFactorCode();
    if (res['success'] == false) {
      throw Exception(
        res['message'] ?? 'Gửi mã xác nhận bật 2FA thất bại',
      );
    }
  }

  Future<UserModel> confirmEnableTwoFactor(String code) async {
    final res = await _authService.confirmEnableTwoFactor(code);
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception(
        res['message'] ?? 'Xác nhận bật 2FA thất bại',
      );
    }
    final user = UserModel.fromJson(data);
    await _storageService.saveUserJson(user.toJson());
    return user;
  }

  Future<void> sendDisableTwoFactorCode() async {
    final res = await _authService.sendDisableTwoFactorCode();
    if (res['success'] == false) {
      throw Exception(
        res['message'] ?? 'Gửi mã xác nhận tắt 2FA thất bại',
      );
    }
  }

  Future<UserModel> confirmDisableTwoFactor(String code) async {
    final res = await _authService.confirmDisableTwoFactor(code);
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw Exception(
        res['message'] ?? 'Xác nhận tắt 2FA thất bại',
      );
    }
    final user = UserModel.fromJson(data);
    await _storageService.saveUserJson(user.toJson());
    return user;
  }

  Future<Map<String, dynamic>> getInstanceInfo() =>
      _authService.getInstanceInfo();

  Future<void> signOut() async {
    try {
      await _authService.signOut(refreshToken: _storageService.refreshToken);
    } catch (_) {
      // Always clear local session even if backend is unreachable
    } finally {
      await _storageService.clearAuth();
    }
  }

  Future<List<EmployeeModel>> getUsers({
    String? role,
    String? status,
  }) async {
    final res = await _authService.getUsers(role: role, status: status);
    final data = res['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => EmployeeModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<EmployeeModel> lockUser(int id) async {
    final res = await _authService.lockUser(id);
    final data = res['data'] as Map<String, dynamic>? ?? {};
    return EmployeeModel.fromJson(data);
  }

  Future<EmployeeModel> unlockUser(int id) async {
    final res = await _authService.unlockUser(id);
    final data = res['data'] as Map<String, dynamic>? ?? {};
    return EmployeeModel.fromJson(data);
  }

  Future<List<UserSessionModel>> getSessions() async {
    final res = await _authService.getSessions();
    final data = res['data'] as List<dynamic>? ?? [];
    return data
        .map((e) => UserSessionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> revokeSession(String sessionId) async {
    final res = await _authService.revokeSession(sessionId);
    if (res['success'] == false) {
      throw Exception(res['message'] ?? 'Không thể thu hồi phiên đăng nhập');
    }
  }

  Future<int> revokeOtherSessions() async {
    final res = await _authService.revokeOtherSessions();
    if (res['success'] == false) {
      throw Exception(
        res['message'] ?? 'Không thể đăng xuất các thiết bị khác',
      );
    }
    final data = res['data'] as Map<String, dynamic>?;
    return (data?['revoked_count'] as num?)?.toInt() ?? 0;
  }

  UserModel? getSavedUser() {
    final token = _storageService.accessToken;
    final json = _storageService.getUserJson();
    if (token == null || token.isEmpty || json == null) return null;
    return UserModel.fromJson(json);
  }

  UserModel _decodeUserFromJwt(String token, {required String fallbackUsername}) {
    try {
      final parts = token.split('.');
      if (parts.length == 3) {
        final normalized = base64Url.normalize(parts[1]);
        final payload = jsonDecode(utf8.decode(base64Url.decode(normalized)))
            as Map<String, dynamic>;
        final id = int.tryParse(payload['sub']?.toString() ?? '') ?? 1;
        final username =
            payload['username'] as String? ?? fallbackUsername;
        final role = payload['role'] as String? ??
            (username.toLowerCase().contains('admin')
                ? 'MANAGER'
                : 'STAFF');
        return UserModel(
          id: id,
          username: username,
          fullName: username,
          role: role,
        );
      }
    } catch (_) {}
    return UserModel(
      id: 1,
      username: fallbackUsername,
      fullName: fallbackUsername,
      role: 'STAFF',
    );
  }
}
