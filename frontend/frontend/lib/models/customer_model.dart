class CustomerLoyaltyModel {
  final String id;
  final String phone;
  final String? fullName;
  final String? zaloChatId;
  final bool zaloLinked;
  final int totalPoints;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CustomerLoyaltyModel({
    required this.id,
    required this.phone,
    this.fullName,
    this.zaloChatId,
    required this.zaloLinked,
    required this.totalPoints,
    required this.createdAt,
    required this.updatedAt,
  });

  CustomerLoyaltyModel copyWith({
    String? id,
    String? phone,
    String? fullName,
    String? zaloChatId,
    bool? zaloLinked,
    int? totalPoints,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CustomerLoyaltyModel(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      fullName: fullName ?? this.fullName,
      zaloChatId: zaloChatId ?? this.zaloChatId,
      zaloLinked: zaloLinked ?? this.zaloLinked,
      totalPoints: totalPoints ?? this.totalPoints,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory CustomerLoyaltyModel.fromJson(Map<String, dynamic> json) {
    return CustomerLoyaltyModel(
      id: json['id']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      fullName: json['fullName'] as String?,
      zaloChatId: json['zaloChatId']?.toString(),
      zaloLinked: json['zaloLinked'] as bool? ?? false,
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class PointTransactionModel {
  final String id;
  final String customerId;
  final String? saleId;
  final int pointsChange;
  final String type; // EARN, REDEEM, ADJUST
  final double orderAmount;
  final String? note;
  final DateTime createdAt;

  const PointTransactionModel({
    required this.id,
    required this.customerId,
    this.saleId,
    required this.pointsChange,
    required this.type,
    required this.orderAmount,
    this.note,
    required this.createdAt,
  });

  factory PointTransactionModel.fromJson(Map<String, dynamic> json) {
    return PointTransactionModel(
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      saleId: json['saleId']?.toString(),
      pointsChange: (json['pointsChange'] as num?)?.toInt() ?? 0,
      type: json['type']?.toString() ?? 'ADJUST',
      orderAmount: (json['orderAmount'] as num?)?.toDouble() ?? 0,
      note: json['note'] as String?,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class CustomersPageResult {
  final List<CustomerLoyaltyModel> items;
  final int total;
  final int limit;
  final int offset;

  const CustomersPageResult({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  factory CustomersPageResult.fromJson(Map<String, dynamic> json) {
    final raw = json['items'] as List<dynamic>? ?? [];
    final items = raw
        .map((e) => CustomerLoyaltyModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return CustomersPageResult(
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      offset: (json['offset'] as num?)?.toInt() ?? 0,
    );
  }
}

class PointTransactionsPageResult {
  final String customerId;
  final int totalPoints;
  final List<PointTransactionModel> items;
  final int total;
  final int limit;
  final int offset;

  const PointTransactionsPageResult({
    required this.customerId,
    required this.totalPoints,
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  factory PointTransactionsPageResult.fromJson(Map<String, dynamic> json) {
    final raw = json['items'] as List<dynamic>? ?? [];
    final items = raw
        .map((e) => PointTransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return PointTransactionsPageResult(
      customerId: json['customerId']?.toString() ?? '',
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
      items: items,
      total: (json['total'] as num?)?.toInt() ?? items.length,
      limit: (json['limit'] as num?)?.toInt() ?? 10,
      offset: (json['offset'] as num?)?.toInt() ?? 0,
    );
  }
}

class ZaloLinkOtpModel {
  final String id;
  final String customerId;
  final String phone;
  final String otpCode;
  final bool hasPendingZaloRequest;
  final int attempts;
  final int maxAttempts;
  final DateTime expiresAt;
  final DateTime createdAt;

  const ZaloLinkOtpModel({
    required this.id,
    required this.customerId,
    required this.phone,
    required this.otpCode,
    required this.hasPendingZaloRequest,
    required this.attempts,
    required this.maxAttempts,
    required this.expiresAt,
    required this.createdAt,
  });

  factory ZaloLinkOtpModel.fromJson(Map<String, dynamic> json) {
    return ZaloLinkOtpModel(
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      otpCode: json['otpCode']?.toString() ?? '',
      hasPendingZaloRequest: json['hasPendingZaloRequest'] as bool? ?? false,
      attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      maxAttempts: (json['maxAttempts'] as num?)?.toInt() ?? 5,
      expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? '') ??
          DateTime.now(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class CustomerZaloOtpResponseModel {
  final String customerId;
  final String phone;
  final bool zaloLinked;
  final ZaloLinkOtpModel? otp;

  const CustomerZaloOtpResponseModel({
    required this.customerId,
    required this.phone,
    required this.zaloLinked,
    this.otp,
  });

  factory CustomerZaloOtpResponseModel.fromJson(Map<String, dynamic> json) {
    return CustomerZaloOtpResponseModel(
      customerId: json['customerId']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      zaloLinked: json['zaloLinked'] as bool? ?? false,
      otp: json['otp'] is Map<String, dynamic>
          ? ZaloLinkOtpModel.fromJson(json['otp'] as Map<String, dynamic>)
          : null,
    );
  }
}

class LoyaltyAwardSummaryModel {
  final String customerId;
  final int pointsEarned;
  final int totalPoints;

  const LoyaltyAwardSummaryModel({
    required this.customerId,
    required this.pointsEarned,
    required this.totalPoints,
  });

  factory LoyaltyAwardSummaryModel.fromJson(Map<String, dynamic> json) {
    return LoyaltyAwardSummaryModel(
      customerId: json['customerId']?.toString() ?? '',
      pointsEarned: (json['pointsEarned'] as num?)?.toInt() ?? 0,
      totalPoints: (json['totalPoints'] as num?)?.toInt() ?? 0,
    );
  }
}
