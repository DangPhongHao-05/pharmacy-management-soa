import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../models/notification_item_model.dart';
import '../viewmodels/notification_viewmodel.dart';

class NotificationView extends StatefulWidget {
  const NotificationView({super.key});

  @override
  State<NotificationView> createState() => _NotificationViewState();
}

class _NotificationViewState extends State<NotificationView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<NotificationViewModel>().loadAlerts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NotificationViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cảnh báo & Thông báo'),
        actions: [
          if (vm.unreadCount > 0)
            TextButton.icon(
              onPressed: vm.markAllRead,
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: const Text('Đọc tất cả'),
            ),
          IconButton(
            tooltip: 'Làm mới',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: vm.loadAlerts,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: vm.isLoading
              ? const LoadingWidget(message: 'Đang tải cảnh báo kho...')
              : vm.errorMessage != null
                  ? EmptyStateWidget(
                      icon: Icons.cloud_off_rounded,
                      title: 'Không tải được cảnh báo kho',
                      subtitle: vm.errorMessage,
                      action: ElevatedButton.icon(
                        onPressed: vm.loadAlerts,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Thử lại'),
                      ),
                    )
                  : vm.items.isEmpty
                  ? const EmptyStateWidget(
                      icon: Icons.notifications_none_rounded,
                      title: 'Không có cảnh báo nào',
                      subtitle:
                          'Tất cả lô thuốc và tồn kho đều đang ở trạng thái an toàn.',
                    )
                  : RefreshIndicator(
                      onRefresh: vm.loadAlerts,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: vm.items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = vm.items[index];
                          final (color, icon) = switch (item.severity) {
                            NotificationSeverity.danger => (
                                AppColors.error,
                                Icons.error_outline_rounded,
                              ),
                            NotificationSeverity.warning => (
                                AppColors.warning,
                                Icons.warning_amber_rounded,
                              ),
                            NotificationSeverity.info => (
                                AppColors.info,
                                Icons.inventory_2_outlined,
                              ),
                          };

                          return Card(
                            child: ListTile(
                              onTap: () => vm.markAsRead(item.id),
                              leading: CircleAvatar(
                                backgroundColor: color.withValues(alpha: 0.14),
                                child: Icon(icon, color: color),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style:
                                          context.textTheme.titleSmall?.copyWith(
                                        fontWeight: item.isRead
                                            ? FontWeight.w500
                                            : FontWeight.bold,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (!item.isRead) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.message),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Mốc thời gian: ${item.timestamp.toDdMmYyyy()}',
                                      style:
                                          context.textTheme.labelSmall?.copyWith(
                                        color: context.colors.onSurface
                                            .withValues(alpha: 0.55),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ),
    );
  }
}
