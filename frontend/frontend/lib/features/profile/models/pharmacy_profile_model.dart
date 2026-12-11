class PharmacyProfileModel {
  final String pharmacyName;
  final String licenseNumber;
  final String phone;
  final String address;

  const PharmacyProfileModel({
    required this.pharmacyName,
    required this.licenseNumber,
    required this.phone,
    required this.address,
  });

  PharmacyProfileModel copyWith({
    String? pharmacyName,
    String? licenseNumber,
    String? phone,
    String? address,
  }) {
    return PharmacyProfileModel(
      pharmacyName: pharmacyName ?? this.pharmacyName,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      phone: phone ?? this.phone,
      address: address ?? this.address,
    );
  }
}
