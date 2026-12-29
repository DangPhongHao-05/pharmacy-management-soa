import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../services/storage_service.dart';

class ApiInterceptor extends Interceptor {
  final StorageService storageService;
  final Dio authDio;

  ApiInterceptor({
    required this.storageService,
    required this.authDio,
  });

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = storageService.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    // Sales Service dev-mode fallback header when JWT_SIGNER_KEY is not set
    final user = storageService.getUserJson();
    if (user != null && user['id'] != null) {
      options.headers['x-user-id'] = user['id'].toString();
    } else {
      options.headers['x-user-id'] = '1';
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401 &&
        !err.requestOptions.path.contains(ApiConstants.signIn) &&
        !err.requestOptions.path.contains(ApiConstants.refreshToken) &&
        !err.requestOptions.path.contains(ApiConstants.verifyTwoFactorSignIn) &&
        !err.requestOptions.path.contains(ApiConstants.resendTwoFactorSignIn)) {
      final refreshToken = storageService.refreshToken;
      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          final refreshRes = await authDio.post(
            ApiConstants.refreshToken,
            options: Options(headers: {'X-Refresh-Token': refreshToken}),
          );
          final data = refreshRes.data?['data'];
          if (data != null && data['access_token'] != null) {
            await storageService.saveTokens(
              accessToken: data['access_token'] as String,
              refreshToken: data['refresh_token'] as String?,
            );

            final retryOptions = err.requestOptions;
            retryOptions.headers['Authorization'] =
                'Bearer ${data['access_token']}';
            final clonedResponse = await authDio.fetch(retryOptions);
            return handler.resolve(clonedResponse);
          }
        } catch (_) {
          await storageService.clearAuth();
        }
      }
    }
    handler.next(err);
  }
}
