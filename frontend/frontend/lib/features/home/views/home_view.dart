import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../imports/views/imports_view.dart';
import '../../medicines/views/medicines_view.dart';
import '../../notification/viewmodels/notification_viewmodel.dart';
import '../../profile/views/profile_view.dart';
import '../../sales/views/sales_pos_view.dart';
import '../viewmodels/home_viewmodel.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  static const _titles = [
    'Tổng quan nhà thuốc',
    'Bán hàng (POS)',
    'Kho & Danh mục thuốc',
    'Nhập kho',
    'Hồ sơ & Cài đặt',
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<HomeViewModel>().loadDashboard();
      context.read<NotificationViewModel>().loadAlerts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final homeVm = context.watch<HomeViewModel>();
    final notifVm = context.watch<NotificationViewModel>();
    final themeCtrl = context.watch<ThemeController>();
    final selected = homeVm.selectedIndex;

    final pages = [
      _DashboardTab(onNavigateTab: homeVm.setTab),
      const SalesPosView(),
      const MedicinesView(),
      const ImportsView(),
      const ProfileView(),
    ];

    final appBar = AppBar(
      automaticallyImplyLeading: false,
      title: Text(
        _titles[selected],
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        IconButton(
          tooltip: themeCtrl.isDark ? 'Chế độ sáng' : 'Chế độ tối',
          icon: Icon(
            themeCtrl.isDark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
          ),
          onPressed: themeCtrl.toggleTheme,
        ),
        Badge(
          isLabelVisible: notifVm.unreadCount > 0,
          label: Text('${notifVm.unreadCount}'),
          child: IconButton(
            tooltip: 'Cảnh báo hạn dùng & tồn kho',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () =>
                Navigator.pushNamed(context, AppRouter.notifications),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );

    if (context.isWide) {
      return PopScope(
        canPop: false,
        child: Scaffold(
          appBar: appBar,
          body: Row(
            children: [
              _WebSidebar(selectedIndex: selected, onSelect: homeVm.setTab),
              const VerticalDivider(width: 1),
              Expanded(child: pages[selected]),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: appBar,
        body: pages[selected],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: homeVm.setTab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Tổng quan',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale_rounded),
            label: 'Bán hàng',
          ),
          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication_rounded),
            label: 'Kho',
          ),
          NavigationDestination(
            icon: Icon(Icons.move_to_inbox_outlined),
            selectedIcon: Icon(Icons.move_to_inbox_rounded),
            label: 'Nhập',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Hồ sơ',
          ),
        ],
      ),
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final void Function(int) onNavigateTab;

  const _DashboardTab({required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final user = context.watch<AuthViewModel>().currentUser;
    final data = vm.dashboard;

    if (vm.isLoading) {
      return const LoadingWidget(message: 'Đang tải dữ liệu nhà thuốc...');
    }

    if (vm.errorMessage != null || data == null) {
      return EmptyStateWidget(
        icon: Icons.cloud_off_rounded,
        title: 'Chưa kết nối được Backend SOA',
        subtitle: vm.errorMessage ?? 'Vui lòng kiểm tra Core / Sales Service',
        action: ElevatedButton.icon(
          onPressed: vm.loadDashboard,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Thử lại'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: vm.loadDashboard,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final kpiCards = [
            _KpiCard(
              title: 'Doanh thu hôm nay',
              value: data.summary.todayRevenue.toVnd(),
              icon: Icons.payments_outlined,
              color: AppColors.primary,
            ),
            _KpiCard(
              title: 'Đơn bán hôm nay',
              value: '${data.summary.todayOrders} đơn',
              icon: Icons.receipt_long_outlined,
              color: AppColors.secondary,
            ),
            _KpiCard(
              title: 'Cảnh báo hạn dùng',
              value: '${data.expiringAlerts.length} lô',
              icon: Icons.warning_amber_rounded,
              color: AppColors.warning,
            ),
            _KpiCard(
              title: 'Thuốc tồn thấp',
              value: '${data.lowStockAlerts.length} loại',
              icon: Icons.inventory_2_outlined,
              color: AppColors.error,
            ),
          ];

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Xin chào, ${user?.fullName ?? 'Dược sĩ'}',
                    style: context.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Theo dõi nhanh tồn kho, hạn sử dụng và hoạt động bán hàng hôm nay',
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: context.colors.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (constraints.maxWidth >= 600)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (int i = 0; i < kpiCards.length; i++) ...[
                            if (i > 0) const SizedBox(width: 12),
                            Expanded(child: kpiCards[i]),
                          ],
                        ],
                      ),
                    )
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int i = 0; i < kpiCards.length; i++) ...[
                              if (i > 0) const SizedBox(width: 12),
                              SizedBox(width: 155, child: kpiCards[i]),
                            ],
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    'Thao tác nhanh',
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ActionChip(
                        avatar: const Icon(
                          Icons.point_of_sale_rounded,
                          size: 18,
                        ),
                        label: const Text('Lập phiếu bán'),
                        onPressed: () => onNavigateTab(1),
                      ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.move_to_inbox_rounded,
                          size: 18,
                        ),
                        label: const Text('Nhập kho'),
                        onPressed: () => onNavigateTab(3),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.medication_outlined, size: 18),
                        label: const Text('Tra cứu thuốc'),
                        onPressed: () => onNavigateTab(2),
                      ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.local_shipping_outlined,
                          size: 18,
                        ),
                        label: const Text('Nhà cung cấp'),
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRouter.suppliers),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.bar_chart_rounded, size: 18),
                        label: const Text('Báo cáo'),
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRouter.reports),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.groups_outlined, size: 18),
                        label: const Text('Nhân viên'),
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRouter.employees),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: AppColors.warning,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Lô thuốc sắp hết hạn / hết hạn',
                                  style: context.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  AppRouter.notifications,
                                ),
                                child: const Text('Xem tất cả'),
                              ),
                            ],
                          ),
                          const Divider(),
                          if (data.expiringAlerts.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text('Không có lô thuốc nào sắp hết hạn.'),
                            )
                          else
                            ...data.expiringAlerts
                                .take(3)
                                .map(
                                  (b) => Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${b.medicineName} (${b.batchNumber})',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'HSD: ${b.expiryDate.toDdMmYyyy()} • Tồn: ${b.quantity} ${b.baseUnit}',
                                                style:
                                                    context.textTheme.bodySmall,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        StatusBadge(
                                          label: b.daysUntilExpiry <= 0
                                              ? 'Hết hạn'
                                              : 'Còn ${b.daysUntilExpiry} ngày',
                                          color: b.daysUntilExpiry <= 0
                                              ? AppColors.error
                                              : AppColors.warning,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.receipt_long_outlined,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Giao dịch bán gần đây',
                                  style: context.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              TextButton(
                                onPressed: () => onNavigateTab(1),
                                child: const Text('POS'),
                              ),
                            ],
                          ),
                          const Divider(),
                          if (data.recentSales.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text('Chưa có giao dịch bán hàng.'),
                            )
                          else
                            ...data.recentSales
                                .take(4)
                                .map(
                                  (s) => Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Đơn #${s.id} • ${s.invoice?.invoiceNumber ?? ''}',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                s.createdAt.toDdMmYyyyHm(),
                                                style:
                                                    context.textTheme.bodySmall,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          s.totalPrice.toVnd(),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WebSidebar extends StatelessWidget {
  final int selectedIndex;
  final void Function(int) onSelect;

  const _WebSidebar({required this.selectedIndex, required this.onSelect});

  static const _items = [
    (
      label: 'Tổng quan',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
    ),
    (
      label: 'Bán hàng',
      icon: Icons.point_of_sale_outlined,
      activeIcon: Icons.point_of_sale_rounded,
    ),
    (
      label: 'Kho thuốc',
      icon: Icons.medication_outlined,
      activeIcon: Icons.medication_rounded,
    ),
    (
      label: 'Nhập kho',
      icon: Icons.move_to_inbox_outlined,
      activeIcon: Icons.move_to_inbox_rounded,
    ),
    (
      label: 'Hồ sơ',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Container(
      key: const Key('web_sidebar'),
      width: 210,
      color: context.theme.cardTheme.color,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            child: Text(
              'Nhà Thuốc ABC',
              style: context.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: primary,
              ),
            ),
          ),
          for (int i = 0; i < _items.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Material(
                color: selectedIndex == i
                    ? primary.withValues(alpha: 0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelect(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selectedIndex == i
                              ? _items[i].activeIcon
                              : _items[i].icon,
                          size: 20,
                          color: selectedIndex == i
                              ? primary
                              : context.colors.onSurface.withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _items[i].label,
                            style: context.textTheme.bodyMedium?.copyWith(
                              fontWeight: selectedIndex == i
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selectedIndex == i
                                  ? primary
                                  : context.colors.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: context.textTheme.bodySmall?.copyWith(
                color: context.colors.onSurface.withValues(alpha: 0.65),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
