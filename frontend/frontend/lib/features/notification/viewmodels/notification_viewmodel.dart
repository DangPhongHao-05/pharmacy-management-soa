import 'package:flutter/foundation.dart';
import '../models/notification_item_model.dart';
import '../repositories/notification_repository.dart';

class NotificationViewModel extends ChangeNotifier {
  final NotificationRepository _repository;

  List<NotificationItemModel> _items = [];
  bool _isLoading = false;
  String? _errorMessage;

  NotificationViewModel(this._repository);

  List<NotificationItemModel> get items => _items;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _items.where((e) => !e.isRead).length;

  Future<void> loadAlerts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _items = await _repository.fetchAlerts();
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
