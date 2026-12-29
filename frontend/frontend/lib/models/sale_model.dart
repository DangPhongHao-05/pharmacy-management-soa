class SaleDetailModel {
  final int id;
  final int saleId;
  final int medicineId;
  final int batchId;
  final String? medicineName;
  final int? medicineUnitId;
  final String? unitName;
  final int conversionFactor;
  final int quantity;
  final int quantityBase;
  final double unitPrice;
  final double lineTotal;
  final double? unitCost;
  final double? totalCost;

  const SaleDetailModel({
    this.id = 0,
    this.saleId = 0,
    required this.medicineId,
    required this.batchId,
    this.medicineName,
    this.medicineUnitId,
    this.unitName,
    this.conversionFactor = 1,
    required this.quantity,
    required this.quantityBase,
    required this.unitPrice,
    required this.lineTotal,
    this.unitCost,
    this.totalCost,
  });

  factory SaleDetailModel.fromJson(Map<String, dynamic> json) {
    return SaleDetailModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      saleId: (json['saleId'] as num?)?.toInt() ?? 0,
      medicineId: (json['medicineId'] as num?)?.toInt() ?? 0,
      batchId: (json['batchId'] as num?)?.toInt() ?? 0,
      medicineName: json['medicineName'] as String?,
      medicineUnitId: (json['medicineUnitId'] as num?)?.toInt(),
      unitName: json['unitName'] as String?,
      conversionFactor: (json['conversionFactor'] as num?)?.toInt() ?? 1,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      quantityBase: (json['quantityBase'] as num?)?.toInt() ?? 0,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? 0,
      unitCost: (json['unitCost'] as num?)?.toDouble(),
      totalCost: (json['totalCost'] as num?)?.toDouble(),
    );
  }
}

class PaymentModel {
  final int id;
  final int saleId;
  final String method; // CASH, TRANSFER, CARD
  final double amount;
  final String paymentStatus;
  final String? transactionReference;
  final double? cashReceived;
  final double? changeAmount;
  final DateTime? paidAt;
  final int? createdBy;

  const PaymentModel({
    required this.id,
    required this.saleId,
    required this.method,
    required this.amount,
    required this.paymentStatus,
    this.transactionReference,
    this.cashReceived,
    this.changeAmount,
    this.paidAt,
    this.createdBy,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      saleId: (json['saleId'] as num?)?.toInt() ?? 0,
      method: json['method'] as String? ?? 'CASH',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      paymentStatus: json['paymentStatus'] as String? ?? 'PAID',
      transactionReference: json['transactionReference'] as String?,
      cashReceived: (json['cashReceived'] as num?)?.toDouble(),
      changeAmount: (json['changeAmount'] as num?)?.toDouble(),
      paidAt: json['paidAt'] != null
          ? DateTime.tryParse(json['paidAt'].toString())
          : null,
      createdBy: (json['createdBy'] as num?)?.toInt(),
    );
  }
}

class InvoiceModel {
  final int id;
  final int saleId;
  final String invoiceNumber;
  final DateTime issuedAt;
  final double totalAmount;

  const InvoiceModel({
    required this.id,
    required this.saleId,
    required this.invoiceNumber,
    required this.issuedAt,
    required this.totalAmount,
  });

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    return InvoiceModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      saleId: (json['saleId'] as num?)?.toInt() ?? 0,
      invoiceNumber: json['invoiceNumber'] as String? ?? '',
      issuedAt: DateTime.tryParse(json['issuedAt']?.toString() ?? '') ??
          DateTime.now(),
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
    );
  }
}

class SaleModel {
  final int id;
  final double subtotal;
  final double discountAmount;
  final double totalPrice;
  final String status; // PENDING, COMPLETED, CANCELLED
  final String paymentStatus; // UNPAID, PARTIAL, PAID
  final DateTime? paidAt;
  final DateTime? stockDeductedAt;
  final DateTime createdAt;
  final int creatorUserId;
  final String? creatorUsername;
  final String? customerId;
  final String? customerPhone;
  final List<SaleDetailModel> details;
  final List<PaymentModel> payments;
  final InvoiceModel? invoice;

  const SaleModel({
    required this.id,
    required this.subtotal,
    required this.discountAmount,
    required this.totalPrice,
    required this.status,
    required this.paymentStatus,
    this.paidAt,
    this.stockDeductedAt,
    required this.createdAt,
    required this.creatorUserId,
    this.creatorUsername,
    this.customerId,
    this.customerPhone,
    this.details = const [],
    this.payments = const [],
    this.invoice,
  });

  factory SaleModel.fromJson(Map<String, dynamic> json) {
    final rawDetails = json['details'] as List<dynamic>? ?? [];
    final rawPayments = json['payments'] as List<dynamic>? ?? [];
    return SaleModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0,
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? 'PENDING',
      paymentStatus: json['paymentStatus'] as String? ?? 'UNPAID',
      paidAt: json['paidAt'] != null
          ? DateTime.tryParse(json['paidAt'].toString())
          : null,
      stockDeductedAt: json['stockDeductedAt'] != null
          ? DateTime.tryParse(json['stockDeductedAt'].toString())
          : null,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      creatorUserId: (json['creatorUserId'] as num?)?.toInt() ?? 1,
      creatorUsername: json['creatorUsername'] as String?,
      customerId: json['customerId']?.toString(),
      customerPhone: json['customerPhone'] as String?,
      details: rawDetails
          .map((e) => SaleDetailModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      payments: rawPayments
          .map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      invoice: json['invoice'] != null
          ? InvoiceModel.fromJson(json['invoice'] as Map<String, dynamic>)
          : null,
    );
  }
}
