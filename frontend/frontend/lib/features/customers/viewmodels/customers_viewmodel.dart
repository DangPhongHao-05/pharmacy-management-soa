import 'package:flutter/foundation.dart';

import '../../../data/repositories/sales_repository.dart';
import '../../../models/customer_model.dart';

class CustomersViewModel extends ChangeNotifier {
  final SalesRepository _salesRepository;

  static const int pageSize = 20;
  static const int txPageSize = 10;

  List<CustomerLoyaltyModel> _customers = [];
  int _total = 0;
  int _page = 0;
  String _search = '';
  bool _isLoading = false;
  String? _errorMessage;

  CustomersViewModel(this._salesRepository);

  SalesRepository get salesRepository => _salesRepository;
  List<CustomerLoyaltyModel> get customers => _customers;
  int get total => _total;
  int get page => _page;
  String get search => _search;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get totalPages => _total == 0 ? 1 : ((_total + pageSize - 1) ~/ pageSize);
  bool get hasPrevPage => _page > 0;
  bool get hasNextPage => (_page + 1) * pageSize < _total;

  Future<void> loadCustomers({int? page, String? search}) async {
    if (page != null) _page = page;
    if (search != null) _search = search;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await _salesRepository.listCustomers(
        limit: pageSize,
        offset: _page * pageSize,
        search: _search.trim().isEmpty ? null : _search.trim(),
      );
      _customers = res.items;
      _total = res.total;
    } catch (e) {
      _errorMessage = 'Không tải được danh sách khách hàng: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<CustomerLoyaltyModel> createCustomer({
    required String phone,
    String? fullName,
  }) async {
    final created = await _salesRepository.createCustomer(
      phone: phone,
      fullName: fullName,
    );
    await loadCustomers(page: 0);
    return created;
  }

  Future<PointTransactionsPageResult> loadCustomerPoints(
    String customerId, {
    int page = 0,
  }) {
    return _salesRepository.getCustomerPoints(
      customerId,
      limit: txPageSize,
      offset: page * txPageSize,
    );
  }

  Future<CustomerLoyaltyModel> redeemPoints({
    required String customerId,
    required int points,
    String? saleId,
    String? note,
  }) async {
    final updated = await _salesRepository.redeemCustomerPoints(
      customerId,
      points: points,
      saleId: saleId,
      note: note,
    );
    await loadCustomers();
    return updated;
  }

  Future<CustomerLoyaltyModel> adjustPoints({
    required String customerId,
    required int pointsChange,
    required String note,
  }) async {
    final updated = await _salesRepository.adjustCustomerPoints(
      customerId,
      pointsChange: pointsChange,
      note: note,
    );
    await loadCustomers();
    return updated;
  }

  Future<CustomerZaloOtpResponseModel> getZaloOtp(String customerId) {
    return _salesRepository.getCustomerZaloOtp(customerId);
  }

  Future<CustomerZaloOtpResponseModel> issueZaloOtp(String customerId) {
    return _salesRepository.issueCustomerZaloOtp(customerId);
  }
}
