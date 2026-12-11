import '../../models/sale_model.dart';
import '../datasources/sales_remote_datasource.dart';

class SalesRepository {
  final SalesRemoteDatasource _remote;

  SalesRepository(this._remote);

  Future<List<SaleModel>> listSales({
    int limit = 20,
    int offset = 0,
    String? status,
    String? paymentStatus,
  }) async {
    final res = await _remote.listSales(
      limit: limit,
      offset: offset,
      status: status,
      paymentStatus: paymentStatus,
    );
    final items = res['items'] as List<dynamic>? ?? [];
    return items
        .map((e) => SaleModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SaleModel> createSale({
    required List<Map<String, dynamic>> items,
    double discountAmount = 0,
  }) async {
    final res = await _remote.createSale({
      'items': items,
      'discountAmount': discountAmount,
    });
    return SaleModel.fromJson(res);
  }

  Future<SaleModel> getSale(int saleId) async {
    final res = await _remote.getSale(saleId);
    return SaleModel.fromJson(res);
  }

  Future<SaleModel> cancelSale(int saleId) async {
    final res = await _remote.cancelSale(saleId);
    return SaleModel.fromJson(res);
  }

  Future<Map<String, dynamic>> getInvoice(int saleId) {
    return _remote.getInvoice(saleId);
  }

  Future<Map<String, dynamic>> createPayment({
    required int saleId,
    required String method,
    required double amount,
    String? transactionReference,
    double? cashReceived,
  }) async {
    return _remote.createPayment(saleId, {
      'method': method,
      'amount': amount,
      if (transactionReference != null && transactionReference.isNotEmpty)
        'transactionReference': transactionReference,
      'cashReceived': ?cashReceived,
    });
  }

  Future<Map<String, dynamic>> createPayosPayment({
    required int saleId,
    double? amount,
    String? description,
  }) {
    return _remote.createPayosPayment(saleId, {
      if (amount != null) 'amount': amount,
      if (description != null && description.isNotEmpty)
        'description': description,
    });
  }

  Future<Map<String, dynamic>> getPayosPaymentStatus({
    required int saleId,
    required int orderCode,
  }) {
    return _remote.getPayosPaymentStatus(saleId, orderCode);
  }

  Future<Map<String, dynamic>> cancelPayosPayment({
    required int saleId,
    required int orderCode,
    String? reason,
  }) {
    return _remote.cancelPayosPayment(saleId, orderCode, reason: reason);
  }
}
