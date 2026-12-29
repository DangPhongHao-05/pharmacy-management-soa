String normalizeRole(String? role) {
  if (role == null) return '';
  final normalized = role.trim().toUpperCase();
  return normalized.startsWith('ROLE_') ? normalized.substring(5) : normalized;
}

bool isManagerRole(String? role) {
  return normalizeRole(role) == 'MANAGER';
}

String roleDisplayLabel(String? role) {
  final norm = normalizeRole(role);
  if (norm == 'MANAGER') return 'Quản lý';
  if (norm == 'ADMIN') return 'Quản trị viên';
  return 'Nhân viên';
}
