import '../../../data/repositories/core_repository.dart';
import '../models/notification_item_model.dart';

class NotificationRepository {
  final CoreRepository _coreRepository;

  NotificationRepository(this._coreRepository);

  Future<List<NotificationItemModel>> fetchAlerts({
    int expiringDays = 90,
    int lowStockThreshold = 50,
  }) async {
    final expiring =
        await _coreRepository.getExpiringAlerts(days: expiringDays);
    final lowStock =
        await _coreRepository.getLowStockAlerts(threshold: lowStockThreshold);

    final List<NotificationItemModel> items = [];

    for (final batch in expiring) {
      final isExpired =
          batch.alertLevel == 'EXPIRED' || batch.daysUntilExpiry <= 0;
      items.add(
        NotificationItemModel(
          id: 'exp_${batch.batchId}',
          title: isExpired
              ? 'Lô thuốc đã hết hạn: ${batch.medicineName}'
              : 'Lô thuốc sắp hết hạn: ${batch.medicineName}',
          message:
              'Số lô ${batch.batchNumber} • Tồn: ${batch.quantity} ${batch.baseUnit} • '
              '${isExpired ? 'Đã quá hạn ${batch.daysUntilExpiry.abs()} ngày' : 'Còn ${batch.daysUntilExpiry} ngày'}',
          severity: isExpired
              ? NotificationSeverity.danger
              : NotificationSeverity.warning,
          timestamp: batch.expiryDate,
        ),
      );
    }

    for (final item in lowStock) {
      items.add(
        NotificationItemModel(
          id: 'low_${item.medicineId}',
          title: 'Tồn kho thấp: ${item.medicineName}',
          message:
              'Khả dụng: ${item.availableQuantity} ${item.baseUnit} (Ngưỡng tối thiểu: ${item.threshold})',
          severity: NotificationSeverity.info,
          timestamp: DateTime.now(),
        ),
      );
    }

    return items;
  }
}
