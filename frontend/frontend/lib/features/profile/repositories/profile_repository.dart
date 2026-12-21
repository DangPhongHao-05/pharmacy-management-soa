import '../../../core/services/storage_service.dart';
import '../models/pharmacy_profile_model.dart';

class ProfileRepository {
  final StorageService? _storageService;

  ProfileRepository([this._storageService]);

  PharmacyProfileModel _cached = const PharmacyProfileModel(
    pharmacyName: 'Nhà Thuốc PharmaSOA',
    licenseNumber: 'GPP-4829/2026-QNU',
    phone: '0256 3846 123',
    address: '170 An Dương Vương, TP. Quy Nhơn, Bình Định',
  );

  Future<PharmacyProfileModel> getPharmacyProfile() async {
    final json = _storageService?.getPharmacyProfileJson();
    if (json != null) {
      _cached = PharmacyProfileModel(
        pharmacyName: json['pharmacyName'] as String? ?? _cached.pharmacyName,
        licenseNumber:
            json['licenseNumber'] as String? ?? _cached.licenseNumber,
        phone: json['phone'] as String? ?? _cached.phone,
        address: json['address'] as String? ?? _cached.address,
      );
    }
    return _cached;
  }

  Future<PharmacyProfileModel> updatePharmacyProfile(
    PharmacyProfileModel updated,
  ) async {
    _cached = updated;
    await _storageService?.savePharmacyProfileJson({
      'pharmacyName': updated.pharmacyName,
      'licenseNumber': updated.licenseNumber,
      'phone': updated.phone,
      'address': updated.address,
    });
    return _cached;
  }
}
