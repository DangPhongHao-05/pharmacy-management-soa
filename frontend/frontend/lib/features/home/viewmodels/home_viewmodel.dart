import 'package:flutter/foundation.dart';
import '../models/home_dashboard_model.dart';
import '../repositories/home_repository.dart';

class HomeViewModel extends ChangeNotifier {
  final HomeRepository _repository;

  HomeDashboardModel? _dashboard;
  int _selectedIndex = 0;
  bool _isLoading = false;
  String? _errorMessage;

  HomeViewModel(this._repository);

  HomeDashboardModel? get dashboard => _dashboard;
  int get selectedIndex => _selectedIndex;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setTab(int index) {
    if (_selectedIndex == index) return;
    _selectedIndex = index;
    notifyListeners();
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _dashboard = await _repository.loadDashboard();
    } catch (e) {
      _errorMessage = 'Không thể kết nối các service backend: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
