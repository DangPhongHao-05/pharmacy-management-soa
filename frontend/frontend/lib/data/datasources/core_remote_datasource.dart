import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';

class CoreRemoteDatasource {
  final DioClient _client;

  CoreRemoteDatasource(this._client);

  // Inventory
  Future<List<dynamic>> getStocks({String? keyword, int? categoryId}) async {
    final res = await _client.coreDio.get(
      ApiConstants.inventoryStocks,
      queryParameters: {
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        'categoryId': ?categoryId,
      },
    );
    return res.data as List<dynamic>;
  }

  Future<List<dynamic>> getMedicineBatches(
    int medicineId, {
    bool onlyInStock = true,
  }) async {
    final res = await _client.coreDio.get(
      ApiConstants.medicineBatches(medicineId),
      queryParameters: {'onlyInStock': onlyInStock},
    );
    return res.data as List<dynamic>;
  }

  Future<List<dynamic>> getExpiringAlerts({int days = 90}) async {
    final res = await _client.coreDio.get(
      ApiConstants.expiringAlerts,
      queryParameters: {'days': days},
    );
    return res.data as List<dynamic>;
  }

  Future<List<dynamic>> getLowStockAlerts({int threshold = 50}) async {
    final res = await _client.coreDio.get(
      ApiConstants.lowStockAlerts,
      queryParameters: {'threshold': threshold},
    );
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> adjustOrRecallStock({
    required int batchId,
    required String movementType,
    required int quantityChange,
    String? reason,
  }) async {
    final res = await _client.coreDio.post(
      ApiConstants.inventoryAdjustments,
      data: {
        'batchId': batchId,
        'movementType': movementType,
        'quantityChange': quantityChange,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getStockMovements({
    int? medicineId,
    int? batchId,
    String? movementType,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final res = await _client.coreDio.get(
      ApiConstants.inventoryMovements,
      queryParameters: {
        'medicineId': ?medicineId,
        'batchId': ?batchId,
        if (movementType != null && movementType.isNotEmpty)
          'movementType': movementType,
        if (fromDate != null) 'fromDate': fromDate.toIso8601String(),
        if (toDate != null) 'toDate': toDate.toIso8601String(),
      },
    );
    return res.data as List<dynamic>;
  }

  // Categories
  Future<List<dynamic>> getCategories() async {
    final res = await _client.coreDio.get(ApiConstants.medicineCategories);
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createCategory(Map<String, dynamic> body) async {
    final res = await _client.coreDio.post(
      ApiConstants.medicineCategories,
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateCategory(
    int id,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.coreDio.put(
      ApiConstants.medicineCategoryById(id),
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<void> deleteCategory(int id) async {
    await _client.coreDio.delete(ApiConstants.medicineCategoryById(id));
  }

  // Suppliers
  Future<List<dynamic>> getSuppliers() async {
    final res = await _client.coreDio.get(ApiConstants.suppliers);
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createSupplier(Map<String, dynamic> body) async {
    final res = await _client.coreDio.post(ApiConstants.suppliers, data: body);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateSupplier(
    int id,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.coreDio.put(
      ApiConstants.supplierById(id),
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<void> deleteSupplier(int id) async {
    await _client.coreDio.delete(ApiConstants.supplierById(id));
  }

  // Import Receipts
  Future<List<dynamic>> getImportReceipts({
    int? supplierId,
    String? status,
  }) async {
    final res = await _client.coreDio.get(
      ApiConstants.importReceipts,
      queryParameters: {
        'supplierId': ?supplierId,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> getImportReceiptById(int id) async {
    final res = await _client.coreDio.get(ApiConstants.importReceiptById(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createImportReceipt(
    Map<String, dynamic> body,
  ) async {
    final res = await _client.coreDio.post(
      ApiConstants.importReceipts,
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateImportReceipt(
    int id,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.coreDio.put(
      ApiConstants.importReceiptById(id),
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<void> confirmImportReceipt(int id) async {
    await _client.coreDio.post(ApiConstants.confirmImportReceipt(id));
  }

  Future<void> deleteImportReceipt(int id) async {
    await _client.coreDio.delete(ApiConstants.importReceiptById(id));
  }

  // Unit Conversions
  Future<List<dynamic>> getUnitConversions(int medicineId) async {
    final res = await _client.coreDio.get(
      ApiConstants.unitConversionsByMedicine(medicineId),
    );
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createUnitConversion(
    Map<String, dynamic> body,
  ) async {
    final res = await _client.coreDio.post(
      ApiConstants.unitConversions,
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateUnitConversion(
    int id,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.coreDio.put(
      ApiConstants.unitConversionById(id),
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<void> deleteUnitConversion(int id) async {
    await _client.coreDio.delete(ApiConstants.unitConversionById(id));
  }

  Future<Map<String, dynamic>> convertUnit(Map<String, dynamic> body) async {
    final res = await _client.coreDio.post(
      ApiConstants.unitConversionConvert,
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  // Medicines
  Future<List<dynamic>> getMedicines({
    int? categoryId,
    String? status,
    String? name,
  }) async {
    final res = await _client.coreDio.get(
      ApiConstants.medicines,
      queryParameters: {
        'category_id': ?categoryId,
        if (status != null && status.isNotEmpty) 'status': status,
        if (name != null && name.isNotEmpty) 'name': name,
      },
    );
    return res.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createMedicine(Map<String, dynamic> body) async {
    final res = await _client.coreDio.post(ApiConstants.medicines, data: body);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateMedicine(
    int id,
    Map<String, dynamic> body,
  ) async {
    final res = await _client.coreDio.put(
      ApiConstants.medicineById(id),
      data: body,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> toggleMedicineStatus(int id) async {
    final res = await _client.coreDio.patch(
      ApiConstants.toggleMedicineStatus(id),
    );
    return res.data as Map<String, dynamic>;
  }

  Future<List<dynamic>> getEmployees() async {
    final res = await _client.coreDio.get(ApiConstants.employees);
    return res.data as List<dynamic>;
  }
}
