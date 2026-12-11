import 'dart:convert';
import '../../../core/services/storage_service.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthRepository {
  final AuthService _authService;
  final StorageService _storageService;

  AuthRepository(this._authService, this._storageService);

  Future<UserModel> signIn({
    required String username,
    required String password,
  }) async {
    final res = await _authService.signIn(
      username: username,
      password: password,
    );
    final data = res['data'] as Map<String, dynamic>?;
    if (data == null || data['access_token'] == null) {
      throw Exception(res['message'] ?? 'Đăng nhập thất bại');
    }

    final accessToken = data['access_token'] as String;
    final refreshToken = data['refresh_token'] as String?;
    await _storageService.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );

    final user = _decodeUserFromJwt(accessToken, fallbackUsername: username);
    await _storageService.saveUserJson(user.toJson());
    return user;
  }

  Future<void> signUp({
    required String username,
    required String password,
  }) async {
    final res = await _authService.signUp(
      username: username,
      password: password,
    );
    if (res['success'] != true) {
      throw Exception(res['message'] ?? 'Đăng ký thất bại');
    }
  }

  Future<void> signOut() async {
    try {
      await _authService.signOut(refreshToken: _storageService.refreshToken);
    } catch (_) {
      // Always clear local session even if backend is unreachable
    } finally {
      await _storageService.clearAuth();
    }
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
                ? 'Admin'
                : 'Pharmacist');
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
      role: 'Pharmacist',
    );
  }
}
