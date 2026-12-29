import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/lg_tokens.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../models/notification_item_model.dart';
import '../viewmodels/notification_viewmodel.dart';

class NotificationView extends StatefulWidget {
  final bool standalone;

  const NotificationView({super.key, this.standalone = false});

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
    final lg = LgColors.of(context);
    final vm = context.watch<NotificationViewModel>();
    final pad = LgSpacing.pagePad(context);

    final content = vm.isLoading && vm.items.isEmpty
        ? const LoadingWidget(message: 'Đang kiểm tra cảnh báo kho...')
        : vm.errorMessage != null && vm.items.isEmpty
            ? EmptyStateWidget(
                icon: Icons.cloud_off_rounded,
                title: 'Không tải được cảnh báo kho',
                subtitle: vm.errorMessage,
                action: LgButton(
                  label: 'Thử lại',
                  icon: Icons.refresh_rounded,
                  onPressed: vm.loadAlerts,
                ),
              )
            : Padding(
                padding: EdgeInsets.all(pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            LgSegmentedControl<String>(
                              items: [
                                ('ALL', 'Tất cả (${vm.items.length})'),
                                (
                                  'EXPIRING',
                                  'Hạn dùng (${vm.items.where((e) => e.id.startsWith('exp_')).length})',
                                ),
                                (
                                  'LOW_STOCK',
                                  'Tồn thấp (${vm.items.where((e) => e.id.startsWith('low_')).length})',
                                ),
                              ],
                              value: vm.typeFilter,
                              onChanged: vm.setTypeFilter,
                            ),
                            SizedBox(
                              width: 145,
                              child: DropdownButtonFormField<int>(
                                initialValue: vm.expiringDays,
                                isExpanded: true,
                                decoration:
                                    const InputDecoration(labelText: 'Số ngày'),
                                items: const [
                                  DropdownMenuItem(value: 30, child: Text('30 ngày')),
                                  DropdownMenuItem(value: 60, child: Text('60 ngày')),
                                  DropdownMenuItem(value: 90, child: Text('90 ngày')),
                                  DropdownMenuItem(
                                      value: 180, child: Text('180 ngày')),
                                ],
                                onChanged: (v) {
                                  if (v != null) vm.loadAlerts(expiringDays: v);
                                },
                              ),
                            ),
                            SizedBox(
                              width: 145,
                              child: DropdownButtonFormField<int>(
                                initialValue: vm.lowStockThreshold,
                                isExpanded: true,
                                decoration:
                                    const InputDecoration(labelText: 'Ngưỡng tồn'),
                                items: const [
                                  DropdownMenuItem(value: 20, child: Text('< 20')),
                                  DropdownMenuItem(value: 50, child: Text('< 50')),
                                  DropdownMenuItem(
                                      value: 100, child: Text('< 100')),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    vm.loadAlerts(lowStockThreshold: v);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            LgButton(
                              label: 'Làm mới',
                              icon: Icons.refresh_rounded,
                              variant: LgButtonVariant.secondary,
                              onPressed: vm.loadAlerts,
                            ),
                            if (vm.unreadCount > 0) ...[
                              const SizedBox(width: 8),
                              LgButton(
                                label: 'Đọc tất cả',
                                variant: LgButtonVariant.ghost,
                                onPressed: vm.markAllRead,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: vm.filteredItems.isEmpty
                          ? const EmptyStateWidget(
                              icon: Icons.check_circle_outline_rounded,
                              title: 'Không có cảnh báo nào',
                              subtitle: 'Tất cả lô thuốc đều trong ngưỡng an toàn.',
                            )
                          : LgCard(
                              padded: false,
                              child: ListView.separated(
                                itemCount: vm.filteredItems.length,
                                separatorBuilder: (_, _) =>
                                    Divider(height: 1, color: lg.hairline),
                                itemBuilder: (_, i) {
                                  final item = vm.filteredItems[i];
                                  final (tone, label, icon) =
                                      switch (item.severity) {
                                    NotificationSeverity.danger => (
                                        LgTone.danger,
                                        'Hết hạn',
                                        Icons.error_outline_rounded,
                                      ),
                                    NotificationSeverity.warning => (
                                        LgTone.warning,
                                        'Sắp hết hạn',
                                        Icons.warning_amber_rounded,
                                      ),
                                    NotificationSeverity.info => (
                                        LgTone.info,
                                        'Tồn thấp',
                                        Icons.inventory_2_outlined,
                                      ),
                                  };
                                  return InkWell(
                                    onTap: () => vm.markAsRead(item.id),
                                    child: Container(
                                      color: item.isRead
                                          ? Colors.transparent
                                          : lg.accent.withValues(alpha: 0.04),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            icon,
                                            size: 18,
                                            color: tone == LgTone.danger
                                                ? lg.dangerText
                                                : tone == LgTone.warning
                                                    ? lg.warningText
                                                    : lg.accentStrong,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Wrap(
                                                  spacing: 8,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    Text(
                                                      item.title,
                                                      style: LgText.headline(lg),
                                                    ),
                                                    LgBadge(
                                                      label: label,
                                                      tone: tone,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  item.message,
                                                  style: LgText.callout(lg),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            item.timestamp.toDdMmYyyy(),
                                            style: LgText.caption(lg),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                  ],
                ),
              );

    if (!widget.standalone) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('Cảnh báo kho')),
      body: content,
    );
  }
}
