import 'package:flutter/foundation.dart';
import '../../../data/repositories/core_repository.dart';
import '../../../data/repositories/sales_repository.dart';
import '../../../models/medicine_model.dart';
import '../../../models/sale_model.dart';

class CartItem {
  final MedicineStockSummaryModel medicine;
  final BatchDetailModel batch;
  final MedicineUnitModel? unit;
  final int quantity;
  final double unitPrice;

  const CartItem({
    required this.medicine,
    required this.batch,
    this.unit,
    required this.quantity,
    required this.unitPrice,
  });

  int get conversionFactor => unit?.conversionToBase ?? 1;
  String get unitName => unit?.unitName ?? medicine.baseUnit;
  int get quantityBase => quantity * conversionFactor;
  double get lineTotal => quantity * unitPrice;

  Map<String, dynamic> toApiJson() => {
        'medicineId': medicine.medicineId,
        'batchId': batch.batchId,
        'medicineName': medicine.medicineName,
        if (unit != null && unit!.id > 0) 'medicineUnitId': unit!.id,
        'unitName': unitName,
        'conversionFactor': conversionFactor,
        'quantity': quantity,
        'unitPrice': unitPrice,
      };
}

class SalesViewModel extends ChangeNotifier {
  final SalesRepository _salesRepository;
  final CoreRepository _coreRepository;

  List<MedicineStockSummaryModel> _medicines = [];
  List<SaleModel> _salesHistory = [];
  final List<CartItem> _cart = [];
  double _discountAmount = 0;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  SalesViewModel(this._salesRepository, this._coreRepository);

  List<MedicineStockSummaryModel> get medicines => _medicines;
  List<SaleModel> get salesHistory => _salesHistory;
  List<CartItem> get cart => List.unmodifiable(_cart);
  double get discountAmount => _discountAmount;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  double get subtotal => _cart.fold(0, (sum, item) => sum + item.lineTotal);
  double get total => (subtotal - _discountAmount).clamp(0, double.infinity);

  Future<void> loadInitial() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _medicines = await _coreRepository.getStocks();
      _salesHistory = await _salesRepository.listSales();
    } catch (e) {
      _errorMessage = 'Không thể tải dữ liệu bán hàng: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<BatchDetailModel>> getAvailableBatches(int medicineId) async {
    final all =
        await _coreRepository.getMedicineBatches(medicineId, onlyInStock: true);
    return all.where((b) => !b.isExpired && b.quantity > 0).toList();
  }

  Future<List<MedicineUnitModel>> getUnitsForMedicine(
    MedicineStockSummaryModel medicine,
  ) async {
    final base = MedicineUnitModel(
      id: 0,
      medicineId: medicine.medicineId,
      unitName: medicine.baseUnit,
      conversionToBase: 1,
    );
    try {
      final conversions =
          await _coreRepository.getUnitConversions(medicine.medicineId);
      return [
        base,
        ...conversions.where(
          (u) => u.unitName.toLowerCase() != medicine.baseUnit.toLowerCase(),
        ),
      ];
    } catch (_) {
      return [base];
    }
  }

  void addToCart(CartItem item) {
    _cart.add(item);
    notifyListeners();
  }

  void removeFromCart(int index) {
    _cart.removeAt(index);
    notifyListeners();
  }

  void setDiscount(double value) {
    _discountAmount = value < 0 ? 0 : value;
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    _discountAmount = 0;
    notifyListeners();
  }

  Future<SaleModel?> submitSale() async {
    if (_cart.isEmpty) return null;
    _isSubmitting = true;
    notifyListeners();
    try {
      final created = await _salesRepository.createSale(
        items: _cart.map((e) => e.toApiJson()).toList(),
        discountAmount: _discountAmount,
      );
      clearCart();
      _salesHistory = await _salesRepository.listSales();
      return created;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<String?> paySale({
    required int saleId,
    required String method,
    required double amount,
    String? transactionReference,
    double? cashReceived,
  }) async {
    try {
      await _salesRepository.createPayment(
        saleId: saleId,
        method: method,
        amount: amount,
        transactionReference: transactionReference,
        cashReceived: cashReceived,
      );
      _salesHistory = await _salesRepository.listSales();
      notifyListeners();
      return null;
    } catch (e) {
      return 'Lỗi thanh toán: $e';
    }
  }

  Future<String?> cancelSale(int saleId) async {
    try {
      await _salesRepository.cancelSale(saleId);
      _salesHistory = await _salesRepository.listSales();
      notifyListeners();
      return null;
    } catch (e) {
      return 'Không thể hủy phiếu: $e';
    }
  }

  Future<Map<String, dynamic>> getInvoice(int saleId) {
    return _salesRepository.getInvoice(saleId);
  }

  Future<Map<String, dynamic>> createPayosPayment({
    required int saleId,
    double? amount,
    String? description,
  }) {
    return _salesRepository.createPayosPayment(
      saleId: saleId,
      amount: amount,
      description: description,
    );
  }

  Future<Map<String, dynamic>> checkPayosPaymentStatus({
    required int saleId,
    required int orderCode,
  }) async {
    final res = await _salesRepository.getPayosPaymentStatus(
      saleId: saleId,
      orderCode: orderCode,
    );
    final payment = res['payment'] as Map<String, dynamic>?;
    if (payment?['paymentStatus'] == 'PAID') {
      _salesHistory = await _salesRepository.listSales();
      notifyListeners();
    }
    return res;
  }

  Future<void> cancelPayosPayment({
    required int saleId,
    required int orderCode,
    String? reason,
  }) async {
    await _salesRepository.cancelPayosPayment(
      saleId: saleId,
      orderCode: orderCode,
      reason: reason,
    );
    _salesHistory = await _salesRepository.listSales();
    notifyListeners();
  }
}
