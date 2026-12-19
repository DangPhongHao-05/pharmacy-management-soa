import 'package:flutter/foundation.dart';
import '../../../data/repositories/core_repository.dart';
import '../../../models/inventory_alert_model.dart';
import '../../../models/medicine_model.dart';

class MedicinesViewModel extends ChangeNotifier {
  final CoreRepository _coreRepository;

  List<MedicineStockSummaryModel> _stocks = [];
  List<MedicineCategoryModel> _categories = [];
  List<StockMovementModel> _movements = [];
  int? _selectedCategoryId;
  String _keyword = '';
  bool _isLoading = false;
  String? _errorMessage;

  MedicinesViewModel(this._coreRepository);

  List<MedicineStockSummaryModel> get stocks => _stocks;
  List<MedicineCategoryModel> get categories => _categories;
  List<StockMovementModel> get movements => _movements;
  int? get selectedCategoryId => _selectedCategoryId;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<List<MedicineStockSummaryModel>> _loadMergedMedicines() async {
    final stockList = await _coreRepository.getStocks(
      keyword: _keyword,
      categoryId: _selectedCategoryId,
    );

    List<MedicineCatalogModel> catalog;
    try {
      catalog = await _coreRepository.getMedicines(
        categoryId: _selectedCategoryId,
        name: _keyword.trim().isEmpty ? null : _keyword.trim(),
      );
    } catch (_) {
      return stockList;
    }

    final stockById = {for (final s in stockList) s.medicineId: s};
    final catNameById = {for (final c in _categories) c.id: c.name};
    final merged = <MedicineStockSummaryModel>[];
    final seenIds = <int>{};

    for (final med in catalog) {
      final stock = stockById[med.id];
      seenIds.add(med.id);
      merged.add(
        MedicineStockSummaryModel(
          medicineId: med.id,
          categoryId: med.categoryId,
          medicineName: med.name,
          baseUnit: med.baseUnit,
          status: med.status,
          totalQuantity: stock?.totalQuantity ?? 0,
          availableQuantity: stock?.availableQuantity ?? 0,
          expiredQuantity: stock?.expiredQuantity ?? 0,
          activeIngredient: stock?.activeIngredient,
          manufacturer: stock?.manufacturer,
          categoryName: stock?.categoryName ?? catNameById[med.categoryId],
          salePrice: med.salePrice,
          units: stock?.units ?? const [],
        ),
      );
    }

    for (final s in stockList) {
      if (!seenIds.contains(s.medicineId)) {
        merged.add(s);
      }
    }

    return merged;
  }

  Future<void> loadInitial() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _categories = await _coreRepository.getCategories();
      _stocks = await _loadMergedMedicines();
      _movements = await _coreRepository.getStockMovements();
    } catch (e) {
      _errorMessage = 'Không thể tải dữ liệu từ Core Service: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> search({
    String? keyword,
    int? categoryId,
    bool clearCategory = false,
  }) async {
    if (keyword != null) _keyword = keyword;
    if (clearCategory) {
      _selectedCategoryId = null;
    } else if (categoryId != null) {
      _selectedCategoryId = categoryId;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _stocks = await _loadMergedMedicines();
    } catch (e) {
      _errorMessage = 'Lỗi tìm kiếm thuốc: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> saveMedicine({
    int? id,
    required int categoryId,
    required String name,
    required String baseUnit,
    required int salePrice,
  }) async {
    try {
      if (id == null) {
        await _coreRepository.createMedicine(
          categoryId: categoryId,
          name: name,
          baseUnit: baseUnit,
          salePrice: salePrice,
        );
      } else {
        await _coreRepository.updateMedicine(
          id: id,
          categoryId: categoryId,
          name: name,
          baseUnit: baseUnit,
          salePrice: salePrice,
        );
      }
      await loadInitial();
      return null;
    } catch (e) {
      return 'Không thể lưu thông tin thuốc: $e';
    }
  }

  Future<String?> toggleMedicineStatus(int id) async {
    try {
      await _coreRepository.toggleMedicineStatus(id);
      await loadInitial();
      return null;
    } catch (e) {
      return 'Không thể đổi trạng thái kinh doanh: $e';
    }
  }

  Future<List<BatchDetailModel>> loadBatches(int medicineId) {
    return _coreRepository.getMedicineBatches(medicineId, onlyInStock: false);
  }

  Future<List<MedicineUnitModel>> loadUnitConversions(int medicineId) {
    return _coreRepository.getUnitConversions(medicineId);
  }

  Future<String?> saveUnitConversion({
    int? id,
    required int medicineId,
    required String unitName,
    required int factor,
  }) async {
    try {
      if (id == null) {
        await _coreRepository.createUnitConversion(
          medicineId: medicineId,
          unitName: unitName,
          factor: factor,
        );
      } else {
        await _coreRepository.updateUnitConversion(
          id: id,
          medicineId: medicineId,
          unitName: unitName,
          factor: factor,
        );
      }
      return null;
    } catch (e) {
      return 'Không thể lưu đơn vị quy đổi: $e';
    }
  }

  Future<String?> deleteUnitConversion(int id) async {
    try {
      await _coreRepository.deleteUnitConversion(id);
      return null;
    } catch (e) {
      return 'Không thể xóa đơn vị quy đổi: $e';
    }
  }

  Future<UnitConversionResultModel> convertUnit({
    required int medicineId,
    required String unitName,
    required num quantity,
  }) {
    return _coreRepository.convertUnit(
      medicineId: medicineId,
      unitName: unitName,
      quantity: quantity,
    );
  }

  Future<String?> adjustOrRecall({
    required int batchId,
    required String movementType,
    required int quantityChange,
    String? reason,
  }) async {
    try {
      await _coreRepository.adjustOrRecallStock(
        batchId: batchId,
        movementType: movementType,
        quantityChange: quantityChange,
        reason: reason,
      );
      await loadInitial();
      return null;
    } catch (e) {
      return 'Không thể cập nhật kho: $e';
    }
  }

  Future<String?> addCategory(String name, String slug) async {
    try {
      await _coreRepository.createCategory(name, slug);
      _categories = await _coreRepository.getCategories();
      notifyListeners();
      return null;
    } catch (e) {
      return 'Lỗi tạo danh mục: $e';
    }
  }
}
