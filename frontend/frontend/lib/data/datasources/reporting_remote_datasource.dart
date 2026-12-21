import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';

class ReportingRemoteDatasource {
  final DioClient _client;

  ReportingRemoteDatasource(this._client);

  Future<Map<String, dynamic>> getSummary({
    int expiringDays = 90,
    int lowStockThreshold = 50,
    bool completedOnly = false,
  }) async {
    final res = await _client.reportingDio.get(
      ApiConstants.reportSummary,
      queryParameters: {
        'expiringDays': expiringDays,
        'lowStockThreshold': lowStockThreshold,
        'completedOnly': completedOnly,
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getRevenueSeries({
    int days = 7,
    bool completedOnly = false,
  }) async {
    final res = await _client.reportingDio.get(
      ApiConstants.reportRevenue,
      queryParameters: {
        'days': days,
        'completedOnly': completedOnly,
      },
    );
    return res.data as List<dynamic>;
  }

  Future<List<dynamic>> getTopMedicines({
    int limit = 5,
    int days = 30,
    bool completedOnly = false,
  }) async {
    final res = await _client.reportingDio.get(
      ApiConstants.reportTopMedicines,
      queryParameters: {
        'limit': limit,
        'days': days,
        'completedOnly': completedOnly,
      },
    );
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> getHealth() async {
    final res = await _client.reportingDio.get(ApiConstants.reportHealth);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getInventoryReport({
    int expiringDays = 90,
    int lowStockThreshold = 50,
  }) async {
    final res = await _client.reportingDio.get(
      ApiConstants.reportInventory,
      queryParameters: {
        'expiringDays': expiringDays,
        'lowStockThreshold': lowStockThreshold,
      },
    );
    return res.data as Map<String, dynamic>;
  }
}
