import 'package:flutter/foundation.dart';
import '../../../data/repositories/core_repository.dart';
import '../../../models/import_receipt_model.dart';
import '../../../models/medicine_model.dart';
import '../../../models/supplier_model.dart';

class ImportsViewModel extends ChangeNotifier {
  final CoreRepository _coreRepository;

  List<ImportReceiptModel> _receipts = [];
  List<SupplierModel> _suppliers = [];
  List<MedicineCatalogModel> _medicines = [];
  final Map<int, List<MedicineUnitModel>> _unitsByMed = {};
  final Set<int> _fetchedUnitIds = {};
  String? _statusFilter;
  int? _supplierFilter;
  bool _isLoading = false;
  String? _errorMessage;

  ImportsViewModel(this._coreRepository);

  List<ImportReceiptModel> get receipts => _receipts;
  List<SupplierModel> get suppliers => _suppliers;
  List<MedicineCatalogModel> get medicines => _medicines;
  Map<int, List<MedicineUnitModel>> get unitsByMed => _unitsByMed;
  String? get statusFilter => _statusFilter;
  int? get supplierFilter => _supplierFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadAll({
    String? status,
    int? supplierId,
    bool clearStatus = false,
    bool clearSupplier = false,
  }) async {
    if (clearStatus) {
      _statusFilter = null;
    } else if (status != null) {
      _statusFilter = status.isEmpty ? null : status;
    }
    if (clearSupplier) {
      _supplierFilter = null;
    } else if (supplierId != null) {
      _supplierFilter = supplierId;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _receipts = await _coreRepository.getImportReceipts(
        supplierId: _supplierFilter,
        status: _statusFilter,
      );
      _suppliers = await _coreRepository.getSuppliers();
      _medicines = await _coreRepository.getMedicines();
    } catch (e) {
      _errorMessage = 'Không thể tải phiếu nhập kho: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<MedicineUnitModel>> loadUnitsForMedicine(int medicineId) async {
    if (_fetchedUnitIds.contains(medicineId)) {
      return _unitsByMed[medicineId] ?? const [];
    }
    _fetchedUnitIds.add(medicineId);
    try {
      final units = await _coreRepository.getUnitConversions(medicineId);
      _unitsByMed[medicineId] = units;
      notifyListeners();
      return units;
    } catch (_) {
      _unitsByMed[medicineId] = const [];
      return const [];
    }
  }

  Future<ImportReceiptModel> getReceiptDetail(int id) {
    return _coreRepository.getImportReceiptById(id);
  }

  Future<String?> createImport({
    required int supplierId,
    required List<ImportDetailModel> details,
  }) async {
    try {
      await _coreRepository.createImportReceipt(
        supplierId: supplierId,
        details: details,
      );
      await loadAll();
      return null;
    } catch (e) {
      return 'Không thể tạo phiếu nhập: $e';
    }
  }

  Future<String?> updateImport({
    required int id,
    required int supplierId,
    required List<ImportDetailModel> details,
  }) async {
    try {
      await _coreRepository.updateImportReceipt(
        id: id,
        supplierId: supplierId,
        details: details,
      );
      await loadAll();
      return null;
    } catch (e) {
      return 'Không thể cập nhật phiếu nhập: $e';
    }
  }

  Future<String?> confirmImport(int id) async {
    try {
      await _coreRepository.confirmImportReceipt(id);
      await loadAll();
      return null;
    } catch (e) {
      return 'Không thể xác nhận phiếu nhập: $e';
    }
  }

  Future<String?> deleteImport(int id) async {
    try {
      await _coreRepository.deleteImportReceipt(id);
      await loadAll();
      return null;
    } catch (e) {
      return 'Không thể xóa phiếu nháp: $e';
    }
  }
}
