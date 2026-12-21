class Validators {
  Validators._();

  static String? requiredField(String? value, {String label = 'Trường này'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label không được để trống';
    }
    return null;
  }

  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập tên đăng nhập';
    }
    if (value.trim().length < 3) {
      return 'Tên đăng nhập phải có ít nhất 3 ký tự';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Vui lòng nhập mật khẩu';
    }
    if (value.length < 6) {
      return 'Mật khẩu phải có ít nhất 6 ký tự';
    }
    return null;
  }

  static String? positiveInt(String? value, {String label = 'Số lượng'}) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập $label';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return '$label phải là số nguyên dương';
    }
    return null;
  }

  static String? positiveNumber(String? value, {String label = 'Giá trị'}) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập $label';
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return '$label phải lớn hơn 0';
    }
    return null;
  }

  static String? nonNegativeNumber(String? value, {String label = 'Giá trị'}) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập $label';
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return '$label không được âm';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final cleaned = value.trim();
    if (!RegExp(r'^[0-9+\-\s]{8,15}$').hasMatch(cleaned)) {
      return 'Số điện thoại không hợp lệ';
    }
    return null;
  }
}
