class ExpiryAlertBatchModel {
  final int batchId;
  final int medicineId;
  final String medicineName;
  final String baseUnit;
  final String batchNumber;
  final DateTime expiryDate;
  final int quantity;
  final int daysUntilExpiry;
  final String alertLevel; // EXPIRED, WITHIN_30_DAYS, WITHIN_60_DAYS, WITHIN_90_DAYS

  const ExpiryAlertBatchModel({
    required this.batchId,
    required this.medicineId,
    required this.medicineName,
    required this.baseUnit,
    required this.batchNumber,
    required this.expiryDate,
    required this.quantity,
    required this.daysUntilExpiry,
    required this.alertLevel,
  });

  factory ExpiryAlertBatchModel.fromJson(Map<String, dynamic> json) {
    return ExpiryAlertBatchModel(
      batchId: (json['batchId'] as num?)?.toInt() ?? 0,
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName'] as String? ?? '',
      baseUnit: json['baseUnit'] as String? ?? '',
      batchNumber: json['batchNumber'] as String? ?? '',
      expiryDate: DateTime.tryParse(json['expiryDate']?.toString() ?? '') ??
          DateTime.now(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      daysUntilExpiry: (json['daysUntilExpiry'] as num?)?.toInt() ?? 0,
      alertLevel: json['alertLevel'] as String? ?? 'WITHIN_90_DAYS',
    );
  }
}

class LowStockAlertModel {
  final int medicineId;
  final String medicineName;
  final String baseUnit;
  final int availableQuantity;
  final int threshold;

  const LowStockAlertModel({
    required this.medicineId,
    required this.medicineName,
    required this.baseUnit,
    required this.availableQuantity,
    required this.threshold,
  });

  factory LowStockAlertModel.fromJson(Map<String, dynamic> json) {
    return LowStockAlertModel(
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName'] as String? ?? '',
      baseUnit: json['baseUnit'] as String? ?? '',
      availableQuantity: (json['availableQuantity'] as num?)?.toInt() ?? 0,
      threshold: (json['threshold'] as num?)?.toInt() ?? 50,
    );
  }
}

class StockMovementModel {
  final int id;
  final int medicineId;
  final String medicineName;
  final String baseUnit;
  final int batchId;
  final String batchNumber;
  final String movementType; // IMPORT, SALE, RECALL, ADJUST
  final int quantityChange;
  final int? referenceId;
  final int createdBy;
  final DateTime createdAt;

  const StockMovementModel({
    required this.id,
    required this.medicineId,
    required this.medicineName,
    required this.baseUnit,
    required this.batchId,
    required this.batchNumber,
    required this.movementType,
    required this.quantityChange,
    this.referenceId,
    required this.createdBy,
    required this.createdAt,
  });

  factory StockMovementModel.fromJson(Map<String, dynamic> json) {
    return StockMovementModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName'] as String? ?? '',
      baseUnit: json['baseUnit'] as String? ?? '',
      batchId: (json['batchId'] as num?)?.toInt() ?? 0,
      batchNumber: json['batchNumber'] as String? ?? '',
      movementType: json['movementType'] as String? ?? 'ADJUST',
      quantityChange: (json['quantityChange'] as num?)?.toInt() ?? 0,
      referenceId: (json['referenceId'] as num?)?.toInt(),
      createdBy: (json['createdBy'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
