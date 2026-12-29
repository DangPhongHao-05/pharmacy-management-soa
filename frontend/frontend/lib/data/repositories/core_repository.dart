import '../../models/import_receipt_model.dart';
import '../../models/inventory_alert_model.dart';
import '../../models/medicine_model.dart';
import '../../models/report_model.dart';
import '../../models/supplier_model.dart';
import '../datasources/core_remote_datasource.dart';

class CoreRepository {
  final CoreRemoteDatasource _remote;

  CoreRepository(this._remote);

  Future<List<MedicineStockSummaryModel>> getStocks({
    String? keyword,
    int? categoryId,
  }) async {
    final list = await _remote.getStocks(
      keyword: keyword,
      categoryId: categoryId,
    );
    return list
        .map(
          (e) => MedicineStockSummaryModel.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }

  Future<List<BatchDetailModel>> getMedicineBatches(
    int medicineId, {
    bool onlyInStock = true,
  }) async {
    final list = await _remote.getMedicineBatches(
      medicineId,
      onlyInStock: onlyInStock,
    );
    return list
        .map((e) => BatchDetailModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ExpiryAlertBatchModel>> getExpiringAlerts({int days = 90}) async {
    final list = await _remote.getExpiringAlerts(days: days);
    return list
        .map((e) => ExpiryAlertBatchModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<LowStockAlertModel>> getLowStockAlerts({
    int threshold = 50,
  }) async {
    final list = await _remote.getLowStockAlerts(threshold: threshold);
    return list
        .map((e) => LowStockAlertModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> adjustOrRecallStock({
    required int batchId,
    required String movementType,
    required int quantityChange,
    String? reason,
  }) async {
    await _remote.adjustOrRecallStock(
      batchId: batchId,
      movementType: movementType,
      quantityChange: quantityChange,
      reason: reason,
    );
  }

  Future<List<StockMovementModel>> getStockMovements({
    int? medicineId,
    int? batchId,
    String? movementType,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final list = await _remote.getStockMovements(
      medicineId: medicineId,
      batchId: batchId,
      movementType: movementType,
      fromDate: fromDate,
      toDate: toDate,
    );
    return list
        .map((e) => StockMovementModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<MedicineCategoryModel>> getCategories() async {
    final list = await _remote.getCategories();
    return list
        .map((e) => MedicineCategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MedicineCategoryModel> createCategory(String name, String slug) async {
    final res = await _remote.createCategory({'name': name, 'slug': slug});
    return MedicineCategoryModel.fromJson(res);
  }

  Future<MedicineCategoryModel> updateCategory(
    int id,
    String name,
    String slug,
  ) async {
    final res = await _remote.updateCategory(id, {'name': name, 'slug': slug});
    return MedicineCategoryModel.fromJson(res);
  }

  Future<void> deleteCategory(int id) => _remote.deleteCategory(id);

  Future<List<SupplierModel>> getSuppliers() async {
    final list = await _remote.getSuppliers();
    return list
        .map((e) => SupplierModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<SupplierModel> createSupplier(SupplierModel supplier) async {
    final res = await _remote.createSupplier(supplier.toJson());
    return SupplierModel.fromJson(res);
  }

  Future<SupplierModel> updateSupplier(int id, SupplierModel supplier) async {
    final res = await _remote.updateSupplier(id, supplier.toJson());
    return SupplierModel.fromJson(res);
  }

  Future<void> deleteSupplier(int id) => _remote.deleteSupplier(id);

  Future<List<ImportReceiptModel>> getImportReceipts({
    int? supplierId,
    String? status,
  }) async {
    final list = await _remote.getImportReceipts(
      supplierId: supplierId,
      status: status,
    );
    return list
        .map((e) => ImportReceiptModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ImportReceiptModel> getImportReceiptById(int id) async {
    final res = await _remote.getImportReceiptById(id);
    return ImportReceiptModel.fromJson(res);
  }

  Future<ImportReceiptModel> createImportReceipt({
    required int supplierId,
    required List<ImportDetailModel> details,
  }) async {
    final res = await _remote.createImportReceipt({
      'supplierId': supplierId,
      'details': details.map((d) => d.toCreateJson()).toList(),
    });
    return ImportReceiptModel.fromJson(res);
  }

  Future<ImportReceiptModel> updateImportReceipt({
    required int id,
    required int supplierId,
    required List<ImportDetailModel> details,
  }) async {
    final res = await _remote.updateImportReceipt(id, {
      'supplierId': supplierId,
      'details': details.map((d) => d.toCreateJson()).toList(),
    });
    return ImportReceiptModel.fromJson(res);
  }

  Future<void> confirmImportReceipt(int id) => _remote.confirmImportReceipt(id);

  Future<void> deleteImportReceipt(int id) => _remote.deleteImportReceipt(id);

  // Unit Conversions (Core Service: /api/UnitConversion)
  Future<List<MedicineUnitModel>> getUnitConversions(int medicineId) async {
    final list = await _remote.getUnitConversions(medicineId);
    return list
        .map((e) => MedicineUnitModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MedicineUnitModel> createUnitConversion({
    required int medicineId,
    required String unitName,
    required int factor,
  }) async {
    final res = await _remote.createUnitConversion({
      'medicineId': medicineId,
      'unitName': unitName,
      'factor': factor,
    });
    return MedicineUnitModel.fromJson(res);
  }

  Future<MedicineUnitModel> updateUnitConversion({
    required int id,
    required int medicineId,
    required String unitName,
    required int factor,
  }) async {
    final res = await _remote.updateUnitConversion(id, {
      'medicineId': medicineId,
      'unitName': unitName,
      'factor': factor,
    });
    return MedicineUnitModel.fromJson(res);
  }

  Future<void> deleteUnitConversion(int id) => _remote.deleteUnitConversion(id);

  Future<UnitConversionResultModel> convertUnit({
    required int medicineId,
    required String unitName,
    required num quantity,
  }) async {
    final res = await _remote.convertUnit({
      'medicineId': medicineId,
      'unitName': unitName,
      'quantity': quantity,
    });
    return UnitConversionResultModel.fromJson(res);
  }

  Future<List<MedicineCatalogModel>> getMedicines({
    int? categoryId,
    String? status,
    String? name,
  }) async {
    final list = await _remote.getMedicines(
      categoryId: categoryId,
      status: status,
      name: name,
    );
    return list
        .map((e) => MedicineCatalogModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MedicineCatalogModel> createMedicine({
    required int categoryId,
    required String name,
    required String baseUnit,
    required int salePrice,
    String? imageUrl,
  }) async {
    final trimmedUrl = imageUrl?.trim();
    final res = await _remote.createMedicine({
      'categoryId': categoryId,
      'name': name,
      'baseUnit': baseUnit,
      'salePrice': salePrice,
      'imageUrl':
          (trimmedUrl != null && trimmedUrl.isNotEmpty) ? trimmedUrl : null,
    });
    return MedicineCatalogModel.fromJson(res);
  }

  Future<MedicineCatalogModel> updateMedicine({
    required int id,
    required int categoryId,
    required String name,
    required String baseUnit,
    required int salePrice,
    String? imageUrl,
  }) async {
    final trimmedUrl = imageUrl?.trim();
    final res = await _remote.updateMedicine(id, {
      'categoryId': categoryId,
      'name': name,
      'baseUnit': baseUnit,
      'salePrice': salePrice,
      'imageUrl':
          (trimmedUrl != null && trimmedUrl.isNotEmpty) ? trimmedUrl : null,
    });
    return MedicineCatalogModel.fromJson(res);
  }

  Future<MedicineCatalogModel> toggleMedicineStatus(int id) async {
    final res = await _remote.toggleMedicineStatus(id);
    return MedicineCatalogModel.fromJson(res);
  }

  Future<List<EmployeeModel>> getEmployees() async {
    final list = await _remote.getEmployees();
    return list
        .map((e) => EmployeeModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
