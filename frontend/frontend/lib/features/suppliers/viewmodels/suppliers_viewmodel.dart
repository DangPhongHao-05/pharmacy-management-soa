import 'package:flutter/foundation.dart';
import '../../../data/repositories/core_repository.dart';
import '../../../models/supplier_model.dart';

class SuppliersViewModel extends ChangeNotifier {
  final CoreRepository _coreRepository;

  List<SupplierModel> _suppliers = [];
  bool _isLoading = false;
  String? _errorMessage;

  SuppliersViewModel(this._coreRepository);

  List<SupplierModel> get suppliers => _suppliers;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadSuppliers() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _suppliers = await _coreRepository.getSuppliers();
    } catch (e) {
      _errorMessage = 'Không thể tải nhà cung cấp: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> saveSupplier({
    int? id,
    required String name,
    String? phone,
    String? address,
  }) async {
    try {
      final model = SupplierModel(
        id: id ?? 0,
        name: name,
        phone: phone,
        address: address,
      );
      if (id == null) {
        await _coreRepository.createSupplier(model);
      } else {
        await _coreRepository.updateSupplier(id, model);
      }
      await loadSuppliers();
      return null;
    } catch (e) {
      return 'Lỗi lưu nhà cung cấp: $e';
    }
  }

  Future<String?> deleteSupplier(int id) async {
    try {
      await _coreRepository.deleteSupplier(id);
      await loadSuppliers();
      return null;
    } catch (e) {
      return 'Không thể xóa nhà cung cấp: $e';
    }
  }
}
