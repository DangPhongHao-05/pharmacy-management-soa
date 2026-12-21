import 'package:flutter/foundation.dart';
import '../models/notification_item_model.dart';
import '../repositories/notification_repository.dart';

class NotificationViewModel extends ChangeNotifier {
  final NotificationRepository _repository;

  List<NotificationItemModel> _items = [];
  int _expiringDays = 90;
  int _lowStockThreshold = 50;
  String _typeFilter = 'ALL'; // ALL, EXPIRING, LOW_STOCK
  bool _isLoading = false;
  String? _errorMessage;

  NotificationViewModel(this._repository);

  List<NotificationItemModel> get items => _items;
  List<NotificationItemModel> get filteredItems {
    if (_typeFilter == 'EXPIRING') {
      return _items.where((e) => e.id.startsWith('exp_')).toList();
    }
    if (_typeFilter == 'LOW_STOCK') {
      return _items.where((e) => e.id.startsWith('low_')).toList();
    }
    return _items;
  }

  int get expiringDays => _expiringDays;
  int get lowStockThreshold => _lowStockThreshold;
  String get typeFilter => _typeFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _items.where((e) => !e.isRead).length;

  void setTypeFilter(String filter) {
    _typeFilter = filter;
    notifyListeners();
  }

  Future<void> loadAlerts({
    int? expiringDays,
    int? lowStockThreshold,
  }) async {
    if (expiringDays != null) _expiringDays = expiringDays;
    if (lowStockThreshold != null) _lowStockThreshold = lowStockThreshold;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _items = await _repository.fetchAlerts(
        expiringDays: _expiringDays,
        lowStockThreshold: _lowStockThreshold,
      );
    } catch (e) {
      _errorMessage = 'Không thể tải cảnh báo kho: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void markAsRead(String id) {
    _items = _items
        .map((e) => e.id == id ? e.copyWith(isRead: true) : e)
        .toList();
    notifyListeners();
  }

  void markAllRead() {
    _items = _items.map((e) => e.copyWith(isRead: true)).toList();
    notifyListeners();
  }
}
