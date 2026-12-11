import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../services/storage_service.dart';
import 'api_interceptor.dart';

class DioClient {
  late final Dio authDio;
  late final Dio coreDio;
  late final Dio salesDio;
  late final Dio reportingDio;

  DioClient(StorageService storageService) {
    authDio = _createBaseDio(ApiConstants.authBaseUrl);
    final interceptor = ApiInterceptor(
      storageService: storageService,
      authDio: authDio,
    );
    authDio.interceptors.add(interceptor);

    coreDio = _createBaseDio(ApiConstants.coreBaseUrl)
      ..interceptors.add(interceptor);

    salesDio = _createBaseDio(ApiConstants.salesBaseUrl)
      ..interceptors.add(interceptor);

    reportingDio = _createBaseDio(ApiConstants.reportingBaseUrl)
      ..interceptors.add(interceptor);
  }

  Dio _createBaseDio(String baseUrl) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 10),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
  }
}
