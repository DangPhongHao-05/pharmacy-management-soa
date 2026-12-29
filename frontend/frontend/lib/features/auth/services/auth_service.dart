import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/dio_client.dart';

class AuthService {
  final DioClient _client;

  AuthService(this._client);

  Future<Map<String, dynamic>> signIn({
    required String username,
    required String password,
  }) async {
    final res = await _client.authDio.post(
      ApiConstants.signIn,
      data: {'username': username, 'password': password},
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> signUp({
    required String username,
    required String password,
    String? displayName,
    String? email,
  }) async {
    final res = await _client.authDio.post(
      ApiConstants.signUp,
      data: {
        'username': username,
        'password': password,
        if (displayName != null && displayName.trim().isNotEmpty)
          'display_name': displayName.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<void> signOut({String? refreshToken}) async {
    await _client.authDio.post(
      ApiConstants.signOut,
      options: Options(
        headers: {
          'X-Refresh-Token': ?refreshToken,
        },
      ),
    );
  }

  Future<Map<String, dynamic>> getCurrentUser() async {
    final res = await _client.authDio.get(ApiConstants.currentUser);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateProfile({
    String? displayName,
    String? email,
  }) async {
    final res = await _client.authDio.put(
      ApiConstants.updateProfile,
      data: {
        if (displayName != null) 'display_name': displayName.trim(),
        if (email != null) 'email': email.trim(),
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final res = await _client.authDio.post(
      ApiConstants.changePassword,
      data: {
        'old_password': oldPassword,
        'new_password': newPassword,
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> sendEmailVerification({String? email}) async {
    final res = await _client.authDio.post(
      ApiConstants.sendEmailVerification,
      data: {
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> verifyEmail(String code) async {
    final res = await _client.authDio.post(
      ApiConstants.verifyEmail,
      data: {'code': code.trim()},
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateTwoFactor(bool enabled) async {
    final res = await _client.authDio.put(
      ApiConstants.updateTwoFactor,
      data: {'enabled': enabled},
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> sendEnableTwoFactorCode() async {
    final res = await _client.authDio.post(ApiConstants.sendEnableTwoFactorCode);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> confirmEnableTwoFactor(String code) async {
    final res = await _client.authDio.post(
      ApiConstants.confirmEnableTwoFactor,
      data: {'code': code.trim()},
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> sendDisableTwoFactorCode() async {
    final res =
        await _client.authDio.post(ApiConstants.sendDisableTwoFactorCode);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> confirmDisableTwoFactor(String code) async {
    final res = await _client.authDio.post(
      ApiConstants.confirmDisableTwoFactor,
      data: {'code': code.trim()},
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> verifyTwoFactorSignIn({
    required String challengeToken,
    required String code,
  }) async {
    final res = await _client.authDio.post(
      ApiConstants.verifyTwoFactorSignIn,
      data: {
        'challenge_token': challengeToken,
        'code': code.trim(),
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> resendTwoFactorSignIn({
    required String challengeToken,
  }) async {
    final res = await _client.authDio.post(
      ApiConstants.resendTwoFactorSignIn,
      data: {'challenge_token': challengeToken},
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getInstanceInfo() async {
    final res = await _client.authDio.get(ApiConstants.authInstance);
    return res.data as Map<String, dynamic>;
  }

  Future<bool> validateToken() async {
    try {
      final res = await _client.authDio.get(ApiConstants.validateToken);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getUsers({
    String? role,
    String? status,
  }) async {
    final res = await _client.authDio.get(
      ApiConstants.users,
      queryParameters: {
        if (role != null && role.isNotEmpty) 'role': role,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> lockUser(int id) async {
    final res = await _client.authDio.patch(ApiConstants.lockUser(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> unlockUser(int id) async {
    final res = await _client.authDio.patch(ApiConstants.unlockUser(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getSessions() async {
    final res = await _client.authDio.get(ApiConstants.sessions);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> revokeSession(String sessionId) async {
    final res = await _client.authDio.delete(
      ApiConstants.revokeSession(sessionId),
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> revokeOtherSessions() async {
    final res = await _client.authDio.delete(ApiConstants.revokeOtherSessions);
    return res.data as Map<String, dynamic>;
  }
}
