import '../models/pharmacy_profile_model.dart';

class ProfileRepository {
  PharmacyProfileModel _cached = const PharmacyProfileModel(
    pharmacyName: 'Nhà Thuốc GPP An Tâm',
    licenseNumber: 'GPP-4829/2026-QNU',
    phone: '0256 3846 123',
    address: '170 An Dương Vương, TP. Quy Nhơn, Bình Định',
  );

  Future<PharmacyProfileModel> getPharmacyProfile() async {
    return _cached;
  }

  Future<PharmacyProfileModel> updatePharmacyProfile(
    PharmacyProfileModel updated,
  ) async {
    _cached = updated;
    return _cached;
  }
}
