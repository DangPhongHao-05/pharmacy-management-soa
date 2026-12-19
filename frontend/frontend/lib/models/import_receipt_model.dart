class ImportDetailModel {
  final int id;
  final int medicineId;
  final String? medicineName;
  final String batchNumber;
  final DateTime expiryDate;
  final int quantity;
  final double importPrice;

  const ImportDetailModel({
    this.id = 0,
    required this.medicineId,
    this.medicineName,
    required this.batchNumber,
    required this.expiryDate,
    required this.quantity,
    required this.importPrice,
  });

  factory ImportDetailModel.fromJson(Map<String, dynamic> json) {
    return ImportDetailModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName'] as String?,
      batchNumber: json['batchNumber'] as String? ?? '',
      expiryDate: DateTime.tryParse(json['expiryDate']?.toString() ?? '') ??
          DateTime.now(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      importPrice: (json['importPrice'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toCreateJson() => {
        'medicineId': medicineId,
        'batchNumber': batchNumber,
        'expiryDate':
            '${expiryDate.year.toString().padLeft(4, '0')}-${expiryDate.month.toString().padLeft(2, '0')}-${expiryDate.day.toString().padLeft(2, '0')}',
        'quantity': quantity,
        'importPrice': importPrice,
      };
}

class ImportReceiptModel {
  final int id;
  final int supplierId;
  final String? supplierName;
  final int creatorUserId;
  final DateTime createdAt;
  final String status; // PENDING, CONFIRMED
  final double totalAmount;
  final List<ImportDetailModel> details;

  const ImportReceiptModel({
    required this.id,
    required this.supplierId,
    this.supplierName,
    required this.creatorUserId,
    required this.createdAt,
    required this.status,
    required this.totalAmount,
    this.details = const [],
  });

  factory ImportReceiptModel.fromJson(Map<String, dynamic> json) {
    final rawDetails = json['details'] as List<dynamic>? ?? [];
    return ImportReceiptModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      supplierId: (json['supplierId'] as num?)?.toInt() ?? 0,
      supplierName: json['supplierName'] as String?,
      creatorUserId: (json['creatorUserId'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      status: json['status'] as String? ?? 'PENDING',
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      details: rawDetails
          .map((e) => ImportDetailModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
