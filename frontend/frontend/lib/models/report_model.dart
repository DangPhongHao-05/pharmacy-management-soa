import 'inventory_alert_model.dart';

class RevenuePointModel {
  final String label;
  final double revenue;
  final double importCost;

  const RevenuePointModel({
    required this.label,
    required this.revenue,
    required this.importCost,
  });
}

class TopMedicineModel {
  final String medicineName;
  final int soldQuantity;
  final double revenue;

  const TopMedicineModel({
    required this.medicineName,
    required this.soldQuantity,
    required this.revenue,
  });
}

class ReportSummaryModel {
  final double todayRevenue;
  final double monthRevenue;
  final int todayOrders;
  final int totalMedicines;
  final int expiringSoonCount;
  final int lowStockCount;
  final List<RevenuePointModel> revenuePoints;
  final List<TopMedicineModel> topMedicines;

  const ReportSummaryModel({
    required this.todayRevenue,
    required this.monthRevenue,
    required this.todayOrders,
    required this.totalMedicines,
    required this.expiringSoonCount,
    required this.lowStockCount,
    required this.revenuePoints,
    required this.topMedicines,
  });
}

class InventoryReportModel {
  final int totalMedicines;
  final int expiringSoonCount;
  final int lowStockCount;
  final List<ExpiryAlertBatchModel> expiringBatches;
  final List<LowStockAlertModel> lowStockItems;

  const InventoryReportModel({
    required this.totalMedicines,
    required this.expiringSoonCount,
    required this.lowStockCount,
    required this.expiringBatches,
    required this.lowStockItems,
  });

  factory InventoryReportModel.fromJson(Map<String, dynamic> json) {
    final rawExpiring = json['expiringBatches'] as List<dynamic>? ?? [];
    final rawLow = json['lowStockItems'] as List<dynamic>? ?? [];
    return InventoryReportModel(
      totalMedicines: (json['totalMedicines'] as num?)?.toInt() ?? 0,
      expiringSoonCount: (json['expiringSoonCount'] as num?)?.toInt() ?? 0,
      lowStockCount: (json['lowStockCount'] as num?)?.toInt() ?? 0,
      expiringBatches: rawExpiring
          .map((e) => ExpiryAlertBatchModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      lowStockItems: rawLow
          .map((e) => LowStockAlertModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class EmployeeModel {
  final int id;
  final String fullName;
  final String email;
  final bool emailVerified;
  final String phone;
  final String role; // MANAGER, STAFF (legacy: Admin, Pharmacist, Staff)
  final String status; // ACTIVE, INACTIVE
  final String username;
  final DateTime? joinedAt;

  const EmployeeModel({
    required this.id,
    required this.fullName,
    this.email = '',
    this.emailVerified = false,
    required this.phone,
    required this.role,
    required this.status,
    required this.username,
    this.joinedAt,
  });

  bool get isActive => status.toUpperCase() == 'ACTIVE';
  bool get isManager =>
      role.toUpperCase() == 'MANAGER' || role.toUpperCase() == 'ADMIN';

  String get initials {
    final name = fullName.trim().isNotEmpty ? fullName.trim() : username;
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).toList();
    if (parts.isEmpty) return 'U';
    return parts.map((p) => p[0].toUpperCase()).join();
  }

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    final username = json['username'] as String? ?? '';
    final display = json['display_name'] as String? ??
        json['displayName'] as String? ??
        json['fullName'] as String?;
    return EmployeeModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fullName: (display != null && display.trim().isNotEmpty)
          ? display.trim()
          : username,
      email: json['email'] as String? ?? '',
      emailVerified: json['email_verified'] as bool? ??
          json['emailVerified'] as bool? ??
          false,
      phone: json['phone'] as String? ?? '',
      role: json['role'] as String? ?? 'STAFF',
      status: json['status'] as String? ?? 'ACTIVE',
      username: username,
      joinedAt: json['joined_at'] != null
          ? DateTime.tryParse(json['joined_at'].toString())
          : null,
    );
  }
}
