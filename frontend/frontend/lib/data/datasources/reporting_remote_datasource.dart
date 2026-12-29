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

  Future<Map<String, dynamic>> getSalesAnalytics({
    int? days,
    String? fromDate,
    String? toDate,
    bool completedOnly = false,
  }) async {
    final res = await _client.reportingDio.get(
      ApiConstants.reportSalesAnalytics,
      queryParameters: {
        'days': ?days,
        if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
        if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
        'completedOnly': completedOnly,
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getInventoryAnalytics({
    int expiringDays = 90,
    int lowStockThreshold = 50,
    int salesWindowDays = 30,
  }) async {
    final res = await _client.reportingDio.get(
      ApiConstants.reportInventoryAnalytics,
      queryParameters: {
        'expiringDays': expiringDays,
        'lowStockThreshold': lowStockThreshold,
        'salesWindowDays': salesWindowDays,
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getProcurementAnalytics({
    int? days,
    String? fromDate,
    String? toDate,
  }) async {
    final res = await _client.reportingDio.get(
      ApiConstants.reportProcurementAnalytics,
      queryParameters: {
        'days': ?days,
        if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
        if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getLoyaltyAnalytics() async {
    final res =
        await _client.reportingDio.get(ApiConstants.reportLoyaltyAnalytics);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getProfitAnalytics({
    int? days,
    String? fromDate,
    String? toDate,
    bool completedOnly = false,
    int expiringDays = 90,
  }) async {
    final res = await _client.reportingDio.get(
      ApiConstants.reportProfitAnalytics,
      queryParameters: {
        'days': ?days,
        if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
        if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
        'completedOnly': completedOnly,
        'expiringDays': expiringDays,
      },
    );
    return res.data as Map<String, dynamic>;
  }
}
