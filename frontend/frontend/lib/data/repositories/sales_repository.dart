import '../../models/sale_model.dart';
import '../datasources/sales_remote_datasource.dart';

class SalesPageResult {
  final List<SaleModel> items;
  final int total;
  final int limit;
  final int offset;

  const SalesPageResult({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });
}

class SalesRepository {
  final SalesRemoteDatasource _remote;

  SalesRepository(this._remote);

  Future<SalesPageResult> listSalesPage({
    int limit = 20,
    int offset = 0,
    String? status,
    String? paymentStatus,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final res = await _remote.listSales(
      limit: limit,
      offset: offset,
      status: status,
      paymentStatus: paymentStatus,
      fromDate: fromDate,
      toDate: toDate,
    );
    final items = (res['items'] as List<dynamic>? ?? [])
        .map((e) => SaleModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return SalesPageResult(
      items: items,
      total: (res['total'] as num?)?.toInt() ?? items.length,
      limit: (res['limit'] as num?)?.toInt() ?? limit,
      offset: (res['offset'] as num?)?.toInt() ?? offset,
    );
  }

  Future<List<SaleModel>> listSales({
    int limit = 20,
    int offset = 0,
    String? status,
    String? paymentStatus,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final page = await listSalesPage(
      limit: limit,
      offset: offset,
      status: status,
      paymentStatus: paymentStatus,
      fromDate: fromDate,
      toDate: toDate,
    );
    return page.items;
  }

  Future<List<PaymentModel>> getSalePayments(int saleId) async {
    final res = await _remote.getSalePayments(saleId);
    final items = res['items'] as List<dynamic>? ?? [];
    return items
        .map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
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
      'amount': ?amount,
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
