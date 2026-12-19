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
  }) async {
    final res = await _client.authDio.post(
      ApiConstants.signUp,
      data: {'username': username, 'password': password},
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
}
