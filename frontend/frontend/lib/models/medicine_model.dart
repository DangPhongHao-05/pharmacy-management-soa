class MedicineCategoryModel {
  final int id;
  final String name;
  final String slug;

  const MedicineCategoryModel({
    required this.id,
    required this.name,
    required this.slug,
  });

  factory MedicineCategoryModel.fromJson(Map<String, dynamic> json) {
    return MedicineCategoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'slug': slug};
}

class MedicineUnitModel {
  final int id;
  final int medicineId;
  final String unitName;
  final int conversionToBase;

  const MedicineUnitModel({
    required this.id,
    required this.medicineId,
    required this.unitName,
    required this.conversionToBase,
  });

  factory MedicineUnitModel.fromJson(Map<String, dynamic> json) {
    return MedicineUnitModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      unitName: json['unitName'] as String? ?? '',
      conversionToBase: (json['factor'] as num?)?.toInt() ??
          (json['conversionToBase'] as num?)?.toInt() ??
          1,
    );
  }
}

class UnitConversionResultModel {
  final int medicineId;
  final String medicineName;
  final String unitName;
  final double quantity;
  final int factor;
  final String baseUnit;
  final double baseQuantity;

  const UnitConversionResultModel({
    required this.medicineId,
    required this.medicineName,
    required this.unitName,
    required this.quantity,
    required this.factor,
    required this.baseUnit,
    required this.baseQuantity,
  });

  factory UnitConversionResultModel.fromJson(Map<String, dynamic> json) {
    return UnitConversionResultModel(
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName'] as String? ?? '',
      unitName: json['unitName'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
      factor: (json['factor'] as num?)?.toInt() ?? 1,
      baseUnit: json['baseUnit'] as String? ?? '',
      baseQuantity: (json['baseQuantity'] as num?)?.toDouble() ?? 0,
    );
  }
}

class MedicineCatalogModel {
  final int id;
  final int categoryId;
  final String name;
  final String baseUnit;
  final double salePrice;
  final String status;
  final String? imageUrl;

  const MedicineCatalogModel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.baseUnit,
    required this.salePrice,
    required this.status,
    this.imageUrl,
  });

  factory MedicineCatalogModel.fromJson(Map<String, dynamic> json) {
    return MedicineCatalogModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      categoryId: (json['categoryId'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      baseUnit: json['baseUnit'] as String? ?? 'Viên',
      salePrice: (json['salePrice'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'ACTIVE',
      imageUrl: json['imageUrl'] as String?,
    );
  }
}

class MedicineStockSummaryModel {
  final int medicineId;
  final int? categoryId;
  final String medicineName;
  final String baseUnit;
  final String status;
  final String? imageUrl;
  final int totalQuantity;
  final int availableQuantity;
  final int expiredQuantity;
  // Extended metadata (optional from Medicines API)
  final String? activeIngredient;
  final String? manufacturer;
  final String? categoryName;
  final double salePrice;
  final List<MedicineUnitModel> units;

  const MedicineStockSummaryModel({
    required this.medicineId,
    this.categoryId,
    required this.medicineName,
    required this.baseUnit,
    required this.status,
    this.imageUrl,
    required this.totalQuantity,
    required this.availableQuantity,
    required this.expiredQuantity,
    this.activeIngredient,
    this.manufacturer,
    this.categoryName,
    this.salePrice = 0,
    this.units = const [],
  });

  factory MedicineStockSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawUnits = json['units'] as List<dynamic>?;
    return MedicineStockSummaryModel(
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      categoryId: (json['categoryId'] as num?)?.toInt(),
      medicineName: json['medicineName'] as String? ?? '',
      baseUnit: json['baseUnit'] as String? ?? 'Viên',
      status: json['status'] as String? ?? 'ACTIVE',
      imageUrl: json['imageUrl'] as String?,
      totalQuantity: (json['totalQuantity'] as num?)?.toInt() ?? 0,
      availableQuantity: (json['availableQuantity'] as num?)?.toInt() ?? 0,
      expiredQuantity: (json['expiredQuantity'] as num?)?.toInt() ?? 0,
      activeIngredient: json['activeIngredient'] as String?,
      manufacturer: json['manufacturer'] as String?,
      categoryName: json['categoryName'] as String?,
      salePrice: (json['salePrice'] as num?)?.toDouble() ?? 5000,
      units: rawUnits
              ?.map((e) => MedicineUnitModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class BatchDetailModel {
  final int batchId;
  final String batchNumber;
  final DateTime expiryDate;
  final int quantity;
  final bool isExpired;
  final int daysUntilExpiry;

  const BatchDetailModel({
    required this.batchId,
    required this.batchNumber,
    required this.expiryDate,
    required this.quantity,
    required this.isExpired,
    required this.daysUntilExpiry,
  });

  factory BatchDetailModel.fromJson(Map<String, dynamic> json) {
    return BatchDetailModel(
      batchId: (json['batchId'] as num?)?.toInt() ?? 0,
      batchNumber: json['batchNumber'] as String? ?? '',
      expiryDate: DateTime.tryParse(json['expiryDate']?.toString() ?? '') ??
          DateTime.now(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      isExpired: json['isExpired'] as bool? ?? false,
      daysUntilExpiry: (json['daysUntilExpiry'] as num?)?.toInt() ?? 0,
    );
  }
}
