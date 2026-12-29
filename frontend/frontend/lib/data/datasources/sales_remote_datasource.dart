import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';

class SalesRemoteDatasource {
  final DioClient _client;

  SalesRemoteDatasource(this._client);

  Future<Map<String, dynamic>> listSales({
    int limit = 20,
    int offset = 0,
    String? status,
    String? paymentStatus,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final res = await _client.salesDio.get(
      ApiConstants.sales,
      queryParameters: {
        'limit': limit,
        'offset': offset,
        if (status != null && status.isNotEmpty) 'status': status,
        if (paymentStatus != null && paymentStatus.isNotEmpty)
          'paymentStatus': paymentStatus,
        if (fromDate != null) 'fromDate': fromDate.toIso8601String(),
        if (toDate != null) 'toDate': toDate.toIso8601String(),
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getSalePayments(int saleId) async {
    final res = await _client.salesDio.get(ApiConstants.salePayments(saleId));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createSale(Map<String, dynamic> body) async {
    final res = await _client.salesDio.post(ApiConstants.sales, data: body);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getSale(int saleId) async {
    final res = await _client.salesDio.get(ApiConstants.saleById(saleId));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> cancelSale(int saleId) async {
    final res = await _client.salesDio.post(ApiConstants.cancelSale(saleId));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getInvoice(int saleId) async {
    final res = await _client.salesDio.get(ApiConstants.saleInvoice(saleId));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createPayment(
    int saleId,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.salesDio.post(
      ApiConstants.salePayments(saleId),
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createPayosPayment(
    int saleId,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.salesDio.post(
      ApiConstants.salePayos(saleId),
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getPayosPaymentStatus(
    int saleId,
    int orderCode,
  ) async {
    final res = await _client.salesDio.get(
      ApiConstants.salePayosStatus(saleId, orderCode),
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> cancelPayosPayment(
    int saleId,
    int orderCode, {
    String? reason,
  }) async {
    final res = await _client.salesDio.post(
      ApiConstants.salePayosCancel(saleId, orderCode),
      data: {
        if (reason != null && reason.isNotEmpty) 'cancellationReason': reason,
      },
    );
    return res.data as Map<String, dynamic>;
  }

  // Customers & Loyalty
  Future<Map<String, dynamic>> listCustomers({
    int limit = 20,
    int offset = 0,
    String? phone,
    String? search,
  }) async {
    final res = await _client.salesDio.get(
      ApiConstants.customers,
      queryParameters: {
        'limit': limit,
        'offset': offset,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createCustomer(Map<String, dynamic> body) async {
    final res = await _client.salesDio.post(ApiConstants.customers, data: body);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getCustomer(
    String customerId, {
    int limit = 10,
    int offset = 0,
  }) async {
    final res = await _client.salesDio.get(
      ApiConstants.customerById(customerId),
      queryParameters: {'limit': limit, 'offset': offset},
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> listCustomerPoints(
    String customerId, {
    int limit = 10,
    int offset = 0,
  }) async {
    final res = await _client.salesDio.get(
      ApiConstants.customerPoints(customerId),
      queryParameters: {'limit': limit, 'offset': offset},
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> redeemCustomerPoints(
    String customerId,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.salesDio.post(
      ApiConstants.customerRedeemPoints(customerId),
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> adjustCustomerPoints(
    String customerId,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.salesDio.post(
      ApiConstants.customerAdjustPoints(customerId),
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getCustomerZaloOtp(String customerId) async {
    final res =
        await _client.salesDio.get(ApiConstants.customerZaloOtp(customerId));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> issueCustomerZaloOtp(String customerId) async {
    final res =
        await _client.salesDio.post(ApiConstants.customerZaloOtp(customerId));
    return res.data as Map<String, dynamic>;
  }
}
