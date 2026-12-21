import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/lg_tokens.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/sale_model.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../employees/views/employees_view.dart';
import '../../imports/views/imports_view.dart';
import '../../medicines/views/medicines_view.dart';
import '../../notification/viewmodels/notification_viewmodel.dart';
import '../../notification/views/notification_view.dart';
import '../../profile/views/profile_view.dart';
import '../../reports/views/reports_view.dart';
import '../../sales/views/sales_pos_view.dart';
import '../../suppliers/views/suppliers_view.dart';
import '../viewmodels/home_viewmodel.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  static const _titles = [
    'Tổng quan',
    'Bán hàng POS',
    'Kho & Thuốc',
    'Nhập kho',
    'Cảnh báo kho',
    'Nhà cung cấp',
    'Nhân viên',
    'Thống kê & Báo cáo',
    'Hồ sơ & Cài đặt',
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<HomeViewModel>().loadDashboard();
      context.read<NotificationViewModel>().loadAlerts();
      context.read<AuthViewModel>().fetchCurrentUser();
    });
  }

  Future<void> _signOut() async {
    final confirmed = await showLgConfirmDialog(
      context: context,
      title: 'Đăng xuất',
      message: 'Bạn có chắc muốn đăng xuất khỏi phiên làm việc hiện tại?',
      confirmLabel: 'Đăng xuất',
      destructive: true,
      icon: Icons.logout_rounded,
    );
    if (!confirmed || !mounted) return;
    await context.read<AuthViewModel>().signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRouter.login,
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final homeVm = context.watch<HomeViewModel>();
    final notifVm = context.watch<NotificationViewModel>();
    final authVm = context.watch<AuthViewModel>();
    final themeCtrl = context.watch<ThemeController>();
    final user = authVm.currentUser;
    final selected = homeVm.selectedIndex.clamp(0, _titles.length - 1);

    final pages = [
      _DashboardTab(onNavigate: homeVm.setTab),
      const SalesPosView(),
      const MedicinesView(),
      const ImportsView(),
      const NotificationView(standalone: false),
      const SuppliersView(standalone: false),
      const EmployeesView(standalone: false),
      const ReportsView(standalone: false),
      const ProfileView(),
    ];

    final sections = [
      const LgNavSection(
        items: [
          LgNavItem(
            id: 0,
            label: 'Tổng quan',
            bottomLabel: 'Tổng quan',
            icon: Icons.home_outlined,
            showInBottomTab: true,
          ),
        ],
      ),
      LgNavSection(
        title: 'Vận hành',
        items: [
          const LgNavItem(
            id: 1,
            label: 'Bán hàng (POS)',
            bottomLabel: 'Bán hàng',
            icon: Icons.point_of_sale_outlined,
            showInBottomTab: true,
          ),
          const LgNavItem(
            id: 2,
            label: 'Kho & Danh mục thuốc',
            bottomLabel: 'Kho',
            icon: Icons.medication_outlined,
            showInBottomTab: true,
          ),
          const LgNavItem(
            id: 3,
            label: 'Nhập kho',
            bottomLabel: 'Nhập',
            icon: Icons.move_to_inbox_outlined,
            showInBottomTab: true,
          ),
          LgNavItem(
            id: 4,
            label: 'Cảnh báo kho',
            icon: Icons.notifications_outlined,
            badgeCount: notifVm.unreadCount,
          ),
        ],
      ),
      const LgNavSection(
        title: 'Quản trị',
        items: [
          LgNavItem(
            id: 5,
            label: 'Nhà cung cấp',
            icon: Icons.local_shipping_outlined,
          ),
          LgNavItem(
            id: 6,
            label: 'Nhân viên',
            icon: Icons.group_outlined,
          ),
          LgNavItem(
            id: 7,
            label: 'Thống kê & Báo cáo',
            icon: Icons.bar_chart_outlined,
          ),
        ],
      ),
      const LgNavSection(
        title: 'Hệ thống',
        items: [
          LgNavItem(
            id: 8,
            label: 'Hồ sơ & Cài đặt',
            bottomLabel: 'Hồ sơ',
            icon: Icons.settings_outlined,
            showInBottomTab: true,
          ),
        ],
      ),
    ];

    final footer = InkWell(
      onTap: () => homeVm.setTab(8),
      borderRadius: LgRadius.controlAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: lg.surface3,
                borderRadius: LgRadius.pillAll,
                border: Border.all(color: lg.hairline),
              ),
              child: Text(
                user?.initials ?? 'U',
                style: LgText.caption(lg, color: lg.ink, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    user?.effectiveName ?? 'Nhân viên',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LgText.headline(lg),
                  ),
                  Text(
                    user?.role ?? 'STAFF',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LgText.caption(lg),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Đăng xuất',
              icon: Icon(Icons.logout_rounded, size: 17, color: lg.ink3),
              visualDensity: VisualDensity.compact,
              onPressed: _signOut,
            ),
          ],
        ),
      ),
    );

    return PopScope(
      canPop: false,
      child: LgAppShell(
        brand: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_pharmacy_outlined, size: 20, color: lg.accentStrong),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'PharmaSOA',
                overflow: TextOverflow.ellipsis,
                style: LgText.title2(lg),
              ),
            ),
          ],
        ),
        brandCollapsed: Icon(
          Icons.local_pharmacy_outlined,
          size: 20,
          color: lg.accentStrong,
        ),
        sections: sections,
        selectedId: selected,
        onSelect: homeVm.setTab,
        sidebarFooter: footer,
        title: _titles[selected],
        toolbarActions: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: lg.canvasSubtle,
              borderRadius: LgRadius.controlAll,
              border: Border.all(color: lg.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: themeCtrl.isDark ? 'Chế độ sáng' : 'Chế độ tối',
                  icon: Icon(
                    themeCtrl.isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    size: 17,
                    color: lg.ink2,
                  ),
                  constraints: const BoxConstraints.tightFor(width: 30, height: 30),
                  padding: EdgeInsets.zero,
                  onPressed: themeCtrl.toggleTheme,
                ),
                Stack(
                  children: [
                    IconButton(
                      tooltip: 'Cảnh báo hạn dùng & tồn kho',
                      icon: Icon(
                        Icons.notifications_outlined,
                        size: 17,
                        color: lg.ink2,
                      ),
                      constraints:
                          const BoxConstraints.tightFor(width: 30, height: 30),
                      padding: EdgeInsets.zero,
                      onPressed: () => homeVm.setTab(4),
                    ),
                    if (notifVm.unreadCount > 0)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: lg.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (selected == 0 && MediaQuery.sizeOf(context).width >= 640) ...[
            const SizedBox(width: 10),
            LgButton(
              label: 'Tạo đơn bán',
              icon: Icons.add_rounded,
              variant: LgButtonVariant.accent,
              onPressed: () => homeVm.setTab(1),
            ),
          ],
        ],
        body: pages[selected],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const _DashboardTab({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<HomeViewModel>();
    final user = context.watch<AuthViewModel>().currentUser;
    final data = vm.dashboard;

    if (vm.isLoading && data == null) {
      return const LoadingWidget(message: 'Đang tải tổng quan...');
    }

    if (vm.errorMessage != null && data == null) {
      return EmptyStateWidget(
        icon: Icons.cloud_off_rounded,
        title: 'Không tải được dữ liệu tổng quan',
        subtitle: vm.errorMessage,
        action: LgButton(
          label: 'Thử lại',
          icon: Icons.refresh_rounded,
          onPressed: vm.loadDashboard,
        ),
      );
    }

    final pad = LgSpacing.pagePad(context);

    return RefreshIndicator(
      onRefresh: () async {
        await vm.loadDashboard();
        if (context.mounted) {
          await context.read<NotificationViewModel>().loadAlerts();
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 960;
          final kpiCols = constraints.maxWidth >= 1024
              ? 4
              : constraints.maxWidth >= 480
                  ? 2
                  : 1;
          final gap = LgSpacing.appGap;
          final kpiWidth =
              (constraints.maxWidth - pad * 2 - (kpiCols - 1) * gap) / kpiCols;

          return ListView(
            padding: EdgeInsets.all(pad),
            children: [
              // Greeting row
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Xin chào, ${user?.effectiveName ?? 'Dược sĩ'}',
                          style: LgText.largeTitle(lg),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Theo dõi doanh thu, đơn bán và tình trạng tồn kho hôm nay.',
                          style: LgText.callout(lg),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  LgButton(
                    label: 'Làm mới',
                    icon: Icons.refresh_rounded,
                    variant: LgButtonVariant.secondary,
                    onPressed: vm.loadDashboard,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // KPI Row
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  SizedBox(
                    width: kpiWidth,
                    child: LgMetric(
                      label: 'Doanh thu hôm nay',
                      value: (data?.summary.todayRevenue ?? 0).toVnd(),
                      icon: Icons.payments_outlined,
                      hint: 'Tổng hợp từ Sales Service',
                      onTap: () => onNavigate(7),
                    ),
                  ),
                  SizedBox(
                    width: kpiWidth,
                    child: LgMetric(
                      label: 'Đơn bán hôm nay',
                      value: '${data?.summary.todayOrders ?? 0}',
                      icon: Icons.receipt_long_outlined,
                      hint: 'Xem lịch sử đơn bán',
                      onTap: () => onNavigate(1),
                    ),
                  ),
                  SizedBox(
                    width: kpiWidth,
                    child: LgMetric(
                      label: 'Lô sắp hết hạn',
                      value: '${data?.summary.expiringSoonCount ?? 0}',
                      badgeLabel: (data?.summary.expiringSoonCount ?? 0) > 0
                          ? 'Cần kiểm tra'
                          : 'Ổn định',
                      badgeTone: (data?.summary.expiringSoonCount ?? 0) > 0
                          ? LgTone.warning
                          : LgTone.success,
                      icon: Icons.event_busy_outlined,
                      hint: 'Trong 90 ngày tới',
                      onTap: () => onNavigate(4),
                    ),
                  ),
                  SizedBox(
                    width: kpiWidth,
                    child: LgMetric(
                      label: 'Thuốc tồn kho thấp',
                      value: '${data?.summary.lowStockCount ?? 0}',
                      badgeLabel: (data?.summary.lowStockCount ?? 0) > 0
                          ? 'Sắp hết'
                          : 'Đủ hàng',
                      badgeTone: (data?.summary.lowStockCount ?? 0) > 0
                          ? LgTone.danger
                          : LgTone.success,
                      icon: Icons.inventory_2_outlined,
                      hint: 'Dưới ngưỡng 50 đơn vị',
                      onTap: () => onNavigate(4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Quick Actions Card
              LgCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Thao tác nhanh', style: LgText.subhead(lg)),
                    const SizedBox(width: 4),
                    LgButton(
                      label: 'Bán hàng (POS)',
                      icon: Icons.point_of_sale_outlined,
                      variant: LgButtonVariant.secondary,
                      onPressed: () => onNavigate(1),
                    ),
                    LgButton(
                      label: 'Lập phiếu nhập',
                      icon: Icons.move_to_inbox_outlined,
                      variant: LgButtonVariant.secondary,
                      onPressed: () => onNavigate(3),
                    ),
                    LgButton(
                      label: 'Danh mục thuốc',
                      icon: Icons.medication_outlined,
                      variant: LgButtonVariant.secondary,
                      onPressed: () => onNavigate(2),
                    ),
                    LgButton(
                      label: 'Nhà cung cấp',
                      icon: Icons.local_shipping_outlined,
                      variant: LgButtonVariant.secondary,
                      onPressed: () => onNavigate(5),
                    ),
                    LgButton(
                      label: 'Xem báo cáo',
                      icon: Icons.bar_chart_outlined,
                      variant: LgButtonVariant.secondary,
                      onPressed: () => onNavigate(7),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2-column Content Split (2:1)
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: _RecentSalesCard(
                        sales: data?.recentSales ?? const [],
                        onViewAll: () => onNavigate(1),
                      ),
                    ),
                    SizedBox(width: gap),
                    Expanded(
                      flex: 1,
                      child: _AlertsCard(
                        data: data,
                        onViewAll: () => onNavigate(4),
                      ),
                    ),
                  ],
                )
              else ...[
                _RecentSalesCard(
                  sales: data?.recentSales ?? const [],
                  onViewAll: () => onNavigate(1),
                ),
                SizedBox(height: gap),
                _AlertsCard(
                  data: data,
                  onViewAll: () => onNavigate(4),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RecentSalesCard extends StatelessWidget {
  final List<SaleModel> sales;
  final VoidCallback onViewAll;

  const _RecentSalesCard({required this.sales, required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    return LgCard(
      padded: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
            child: LgCardHeader(
              title: 'Đơn bán gần đây',
              caption: 'Các hóa đơn mới nhất trong hệ thống',
              padding: EdgeInsets.zero,
              action: LgButton(
                label: 'Xem tất cả',
                variant: LgButtonVariant.ghost,
                size: LgButtonSize.xs,
                onPressed: onViewAll,
              ),
            ),
          ),
          LgDataTable<SaleModel>(
            minWidth: 500,
            rows: sales.take(5).toList(),
            onRowTap: (_) => onViewAll(),
            emptyWidget: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Chưa có đơn bán nào.',
                textAlign: TextAlign.center,
                style: LgText.callout(lg),
              ),
            ),
            columns: [
              LgTableColumn(
                header: 'Mã Đơn',
                width: 96,
                cell: (_, s) => Text(
                  '#${s.id}',
                  style: LgText.tabular(lg, weight: FontWeight.w600),
                ),
              ),
              LgTableColumn(
                header: 'Thời Gian',
                flex: 2,
                cell: (_, s) => Text(
                  s.createdAt.toDateTimeShort(),
                  style: LgText.callout(lg),
                ),
              ),
              LgTableColumn(
                header: 'Trạng Thái',
                width: 120,
                cell: (_, s) => LgBadge(
                  label: s.status == 'COMPLETED'
                      ? 'Hoàn tất'
                      : s.status == 'CANCELLED'
                          ? 'Đã hủy'
                          : 'Chờ thu tiền',
                  tone: s.status == 'COMPLETED'
                      ? LgTone.success
                      : s.status == 'CANCELLED'
                          ? LgTone.danger
                          : LgTone.warning,
                ),
              ),
              LgTableColumn(
                header: 'Tổng Tiền',
                width: 130,
                align: TextAlign.end,
                cell: (_, s) => Text(
                  s.totalPrice.toVnd(),
                  style: LgText.tabular(lg, weight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AlertsCard extends StatelessWidget {
  final dynamic data;
  final VoidCallback onViewAll;

  const _AlertsCard({required this.data, required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final expiring = (data?.expiringAlerts as List?) ?? const [];

    return LgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LgCardHeader(
            title: 'Cảnh báo hạn dùng',
            caption: 'Ưu tiên xử lý FEFO',
            action: LgButton(
              label: 'Chi tiết',
              variant: LgButtonVariant.ghost,
              size: LgButtonSize.xs,
              onPressed: onViewAll,
            ),
          ),
          if (expiring.isEmpty)
            Text(
              'Không có lô thuốc sắp hết hạn trong 90 ngày.',
              style: LgText.callout(lg),
            )
          else
            for (int i = 0; i < expiring.take(4).length; i++) ...[
              Builder(builder: (_) {
                final b = expiring[i];
                final isDanger = b.daysUntilExpiry <= 30;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.medicineName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LgText.headline(lg),
                            ),
                            Text(
                              'Lô ${b.batchNumber} • Tồn ${b.quantity} ${b.baseUnit}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LgText.subhead(lg),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      LgBadge(
                        label: '${b.daysUntilExpiry} ngày',
                        tone: isDanger ? LgTone.danger : LgTone.warning,
                        tabular: true,
                      ),
                    ],
                  ),
                );
              }),
              if (i < expiring.take(4).length - 1)
                Divider(height: 1, color: lg.hairline),
            ],
        ],
      ),
    );
  }
}
