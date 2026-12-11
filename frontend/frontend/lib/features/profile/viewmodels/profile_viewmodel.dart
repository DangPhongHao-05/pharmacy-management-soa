import 'package:flutter/foundation.dart';
import '../models/pharmacy_profile_model.dart';
import '../repositories/profile_repository.dart';

class ProfileViewModel extends ChangeNotifier {
  final ProfileRepository _repository;

  PharmacyProfileModel? _pharmacy;
  bool _isLoading = false;

  ProfileViewModel(this._repository);

  PharmacyProfileModel? get pharmacy => _pharmacy;
  bool get isLoading => _isLoading;

  Future<void> loadProfile() async {
    _isLoading = true;
    notifyListeners();
    try {
      _pharmacy = await _repository.getPharmacyProfile();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updatePharmacy(PharmacyProfileModel updated) async {
    _pharmacy = await _repository.updatePharmacyProfile(updated);
    notifyListeners();
  }
}
