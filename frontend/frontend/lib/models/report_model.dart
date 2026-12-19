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

class EmployeeModel {
  final int id;
  final String fullName;
  final String phone;
  final String role; // MANAGER, STAFF (legacy: Admin, Pharmacist, Staff)
  final String status; // ACTIVE, INACTIVE
  final String username;

  const EmployeeModel({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.status,
    required this.username,
  });

  bool get isActive => status.toUpperCase() == 'ACTIVE';
  bool get isManager =>
      role.toUpperCase() == 'MANAGER' || role.toUpperCase() == 'ADMIN';

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    final username = json['username'] as String? ?? '';
    return EmployeeModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fullName: json['displayName'] as String? ??
          json['fullName'] as String? ??
          username,
      phone: json['phone'] as String? ?? '',
      role: json['role'] as String? ?? 'STAFF',
      status: json['status'] as String? ?? 'ACTIVE',
      username: username,
    );
  }
}
