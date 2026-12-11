import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';

class ReportingRemoteDatasource {
  final DioClient _client;

  ReportingRemoteDatasource(this._client);

  Future<Map<String, dynamic>> getSummary() async {
    final res = await _client.reportingDio.get(ApiConstants.reportSummary);
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getRevenueSeries() async {
    final res = await _client.reportingDio.get(ApiConstants.reportRevenue);
    return res.data as List<dynamic>;
  }

  Future<List<dynamic>> getTopMedicines() async {
    final res = await _client.reportingDio.get(ApiConstants.reportTopMedicines);
    return res.data as List<dynamic>;
  }
}
