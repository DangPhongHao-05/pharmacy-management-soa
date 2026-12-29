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
import '../../auth/utils/role_utils.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../customers/views/customers_view.dart';
import '../../employees/views/employees_view.dart';
import '../../imports/views/imports_view.dart';
import '../../medicines/views/medicines_view.dart';
import '../../notification/models/notification_item_model.dart';
import '../../notification/viewmodels/notification_viewmodel.dart';
import '../../notification/views/notification_view.dart';
import '../../profile/views/profile_view.dart';
import '../../profile/views/settings_view.dart';
import '../../reports/views/reports_view.dart';
import '../../sales/views/sales_pos_view.dart';
import '../../suppliers/views/suppliers_view.dart';
import '../viewmodels/home_viewmodel.dart';
import '../widgets/command_palette_dialog.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  static const _titles = [
    'Tổng quan',
    'Bán hàng (POS)',
    'Khách hàng & Tích điểm',
    'Kho & Thuốc',
    'Nhập kho',
    'Cảnh báo kho',
    'Nhà cung cấp',
    'Nhân viên',
    'Thống kê & Báo cáo',
    'Hồ sơ cá nhân',
    'Cài đặt hệ thống',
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

  void _openCommandPalette() {
    final authVm = context.read<AuthViewModel>();
    final themeCtrl = context.read<ThemeController>();
    final homeVm = context.read<HomeViewModel>();
    final notifVm = context.read<NotificationViewModel>();
    showCommandPaletteDialog(
      context: context,
      onNavigateTab: homeVm.setTab,
      isDark: themeCtrl.isDark,
      onToggleTheme: themeCtrl.toggleTheme,
      alertCount: notifVm.items.length,
      isManager: authVm.isManager,
    );
  }

  Widget _accessDeniedCard(
    BuildContext context, {
    required String message,
    required VoidCallback onGoHome,
  }) {
    return Padding(
      padding: EdgeInsets.all(LgSpacing.pagePad(context)),
      child: LgCard(
        child: EmptyStateWidget(
          icon: Icons.admin_panel_settings_outlined,
          title: 'Không có quyền truy cập',
          subtitle: message,
          action: LgButton(
            label: 'Về tổng quan',
            onPressed: onGoHome,
          ),
        ),
      ),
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
    final isManager = authVm.isManager;
    final alertCount = notifVm.items.length;
    final selected = homeVm.selectedIndex.clamp(0, _titles.length - 1);
    final isCompact = MediaQuery.sizeOf(context).width < 768;

    final pages = [
      _DashboardTab(
        onNavigate: homeVm.setTab,
        isManager: isManager,
      ),
      const SalesPosView(),
      const CustomersView(standalone: false),
      const MedicinesView(),
      const ImportsView(),
      const NotificationView(standalone: false),
      const SuppliersView(standalone: false),
      isManager
          ? const EmployeesView(standalone: false)
          : _accessDeniedCard(
              context,
              message:
                  'Chức năng quản lý nhân viên chỉ dành cho Quản lý (MANAGER).',
              onGoHome: () => homeVm.setTab(0),
            ),
      isManager
          ? const ReportsView(standalone: false)
          : _accessDeniedCard(
              context,
              message:
                  'Báo cáo doanh thu và thống kê chỉ dành cho Quản lý (MANAGER).',
              onGoHome: () => homeVm.setTab(0),
            ),
      ProfileView(onBack: () => homeVm.setTab(0)),
      SettingsView(onBack: () => homeVm.setTab(0)),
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
            icon: Icons.add_shopping_cart_outlined,
            showInBottomTab: true,
          ),
          const LgNavItem(
            id: 2,
            label: 'Khách hàng & Điểm',
            icon: Icons.badge_outlined,
          ),
          const LgNavItem(
            id: 3,
            label: 'Kho & Thuốc',
            bottomLabel: 'Kho thuốc',
            icon: Icons.science_outlined,
            showInBottomTab: true,
          ),
          const LgNavItem(
            id: 4,
            label: 'Nhập kho',
            icon: Icons.inventory_2_outlined,
          ),
          LgNavItem(
            id: 5,
            label: 'Cảnh báo kho',
            bottomLabel: 'Cảnh báo',
            icon: Icons.notifications_outlined,
            badgeCount: alertCount,
            showInBottomTab: true,
          ),
        ],
      ),
      LgNavSection(
        title: 'Quản trị',
        items: [
          const LgNavItem(
            id: 6,
            label: 'Nhà cung cấp',
            icon: Icons.domain_outlined,
          ),
          if (isManager) ...[
            const LgNavItem(
              id: 7,
              label: 'Nhân viên',
              icon: Icons.group_outlined,
            ),
            const LgNavItem(
              id: 8,
              label: 'Thống kê & Báo cáo',
              icon: Icons.analytics_outlined,
            ),
          ],
        ],
      ),
    ];

    const footerNavItems = [
      LgNavItem(
        id: 9,
        label: 'Hồ sơ cá nhân',
        icon: Icons.person_outline_rounded,
      ),
      LgNavItem(
        id: 10,
        label: 'Cài đặt hệ thống',
        icon: Icons.settings_outlined,
      ),
    ];

    final brandBadge = Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: lg.accentFill,
        borderRadius: LgRadius.controlAll,
      ),
      child: Icon(
        Icons.science_outlined,
        size: 16,
        color: lg.accentInk,
      ),
    );

    return PopScope(
      canPop: false,
      child: LgAppShell(
        brand: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            brandBadge,
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'PharmacySOA',
                overflow: TextOverflow.ellipsis,
                style: LgText.title3(lg),
              ),
            ),
          ],
        ),
        brandCollapsed: brandBadge,
        onBrandTap: () => homeVm.setTab(0),
        rootBreadcrumb: 'PharmacySOA',
        sections: sections,
        footerNavItems: footerNavItems,
        selectedId: selected,
        onSelect: homeVm.setTab,
        onOpenCommandPalette: _openCommandPalette,
        title: _titles[selected],
        toolbarActions: [
          // Command Palette trigger
          if (!isCompact)
            InkWell(
              onTap: _openCommandPalette,
              borderRadius: LgRadius.controlAll,
              child: Container(
                height: 32,
                width: 196,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: lg.canvasSubtle,
                  borderRadius: LgRadius.controlAll,
                  border: Border.all(color: lg.hairlineStrong),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, size: 15, color: lg.ink3),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Tìm nhanh…',
                        overflow: TextOverflow.ellipsis,
                        style: LgText.callout(lg),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: lg.surface,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: lg.hairline),
                      ),
                      child: Text(
                        'Ctrl K',
                        style: LgText.caption(lg, color: lg.ink3),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Tìm nhanh',
              icon: Icon(Icons.search_rounded, size: 18, color: lg.ink2),
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              padding: EdgeInsets.zero,
              onPressed: _openCommandPalette,
            ),
          const SizedBox(width: 6),

          // Quick POS trigger
          if (!isCompact) ...[
            LgButton(
              label: 'Bán hàng',
              icon: Icons.add_shopping_cart_outlined,
              variant: LgButtonVariant.secondary,
              onPressed: () => homeVm.setTab(1),
            ),
            const SizedBox(width: 4),
          ],

          // Quick Add menu
          PopupMenuButton<int>(
            tooltip: 'Thao tác nhanh',
            icon: Icon(Icons.add_rounded, size: 19, color: lg.ink2),
            onSelected: homeVm.setTab,
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 1,
                child: Row(
                  children: [
                    Icon(Icons.add_shopping_cart_outlined, size: 17),
                    SizedBox(width: 8),
                    Text('Tạo đơn bán (POS)'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 4,
                child: Row(
                  children: [
                    Icon(Icons.inventory_2_outlined, size: 17),
                    SizedBox(width: 8),
                    Text('Lập phiếu nhập kho'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 3,
                child: Row(
                  children: [
                    Icon(Icons.science_outlined, size: 17),
                    SizedBox(width: 8),
                    Text('Kho & Danh mục thuốc'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 6,
                child: Row(
                  children: [
                    Icon(Icons.domain_outlined, size: 17),
                    SizedBox(width: 8),
                    Text('Nhà cung cấp'),
                  ],
                ),
              ),
            ],
          ),

          // Alerts popup button
          PopupMenuButton<int>(
            tooltip: 'Cảnh báo kho',
            onOpened: () => notifVm.loadAlerts(),
            onSelected: (_) => homeVm.setTab(5),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(Icons.notifications_outlined, size: 19, color: lg.ink2),
                if (alertCount > 0)
                  Positioned(
                    top: -1,
                    right: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: lg.accentFill,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            itemBuilder: (_) {
              final items = notifVm.items;
              return [
                PopupMenuItem<int>(
                  value: -1,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Cảnh báo kho ($alertCount)',
                        style: LgText.headline(lg),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Xem tất cả',
                        style: LgText.caption(
                          lg,
                          color: lg.accentStrong,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                if (items.isEmpty)
                  PopupMenuItem<int>(
                    value: -1,
                    child: Text(
                      'Không có cảnh báo tồn kho hay hạn dùng.',
                      style: LgText.callout(lg),
                    ),
                  )
                else
                  for (final it in items.take(6))
                    PopupMenuItem<int>(
                      value: 5,
                      child: SizedBox(
                        width: 260,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: it.severity ==
                                            NotificationSeverity.danger
                                        ? lg.danger
                                        : it.severity ==
                                                NotificationSeverity.warning
                                            ? lg.warning
                                            : lg.accentStrong,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    it.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: LgText.callout(
                                      lg,
                                      color: lg.ink,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 12, top: 2),
                              child: Text(
                                it.message,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LgText.caption(lg),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              ];
            },
          ),

          // Theme toggle
          IconButton(
            tooltip: themeCtrl.isDark
                ? 'Chuyển sang giao diện sáng'
                : 'Chuyển sang giao diện tối',
            icon: Icon(
              themeCtrl.isDark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              size: 18,
              color: lg.ink2,
            ),
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
            onPressed: themeCtrl.toggleTheme,
          ),

          // User menu
          PopupMenuButton<String>(
            tooltip: 'Tài khoản người dùng',
            onSelected: (value) {
              if (value == 'profile') {
                homeVm.setTab(9);
              } else if (value == 'settings') {
                homeVm.setTab(10);
              } else if (value == 'logout') {
                _signOut();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      user?.effectiveName ?? 'Dược sĩ',
                      style: LgText.headline(lg),
                    ),
                    Text(
                      (user?.email != null && user!.email!.isNotEmpty)
                          ? user.email!
                          : '@${user?.username ?? 'user'}',
                      style: LgText.caption(lg),
                    ),
                    const SizedBox(height: 6),
                    LgBadge(
                      label: roleDisplayLabel(user?.role),
                      tone: LgTone.neutral,
                      dot: false,
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded, size: 17),
                    SizedBox(width: 8),
                    Text('Hồ sơ cá nhân'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined, size: 17),
                    SizedBox(width: 8),
                    Text('Cài đặt hệ thống'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 17, color: lg.dangerText),
                    const SizedBox(width: 8),
                    Text(
                      'Đăng xuất',
                      style: TextStyle(color: lg.dangerText),
                    ),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: lg.surface3,
                      borderRadius: LgRadius.pillAll,
                      border: Border.all(color: lg.hairline),
                    ),
                    child: Text(
                      user?.initials ?? 'U',
                      style: LgText.caption(
                        lg,
                        color: lg.ink,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!isCompact) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: Text(
                        user?.effectiveName ?? 'Dược sĩ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LgText.subhead(lg, color: lg.ink),
                      ),
                    ),
                    Icon(Icons.expand_more_rounded, size: 15, color: lg.ink3),
                  ],
                ],
              ),
            ),
          ),
        ],
        body: pages[selected],
      ),
    );
  }
}

class _DashboardTab extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  final bool isManager;

  const _DashboardTab({
    required this.onNavigate,
    required this.isManager,
  });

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
    final expiringCount = data?.summary.expiringSoonCount ?? 0;
    final lowStockCount = data?.summary.lowStockCount ?? 0;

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
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                runSpacing: 10,
                children: [
                  Column(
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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LgButton(
                        label: 'Làm mới',
                        icon: Icons.refresh_rounded,
                        variant: LgButtonVariant.secondary,
                        onPressed: vm.loadDashboard,
                      ),
                      const SizedBox(width: 8),
                      LgButton(
                        label: 'Tạo đơn bán',
                        icon: Icons.add_rounded,
                        onPressed: () => onNavigate(1),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Action-Required Alert Strip
              if (expiringCount > 0 || lowStockCount > 0) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: lg.surface,
                    borderRadius: LgRadius.cardAll,
                    border: Border.all(color: lg.hairline),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            size: 16,
                            color: lg.warningText,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Cần xử lý:',
                            style: LgText.subhead(lg, color: lg.ink),
                          ),
                        ],
                      ),
                      if (expiringCount > 0)
                        InkWell(
                          onTap: () => onNavigate(5),
                          borderRadius: LgRadius.controlAll,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: lg.danger.withValues(alpha: 0.1),
                              borderRadius: LgRadius.controlAll,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$expiringCount lô sắp hết hạn',
                                  style: LgText.caption(
                                    lg,
                                    color: lg.dangerText,
                                    weight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 13,
                                  color: lg.dangerText,
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (lowStockCount > 0)
                        InkWell(
                          onTap: () => onNavigate(5),
                          borderRadius: LgRadius.controlAll,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: lg.warning.withValues(alpha: 0.12),
                              borderRadius: LgRadius.controlAll,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$lowStockCount thuốc tồn kho thấp',
                                  style: LgText.caption(
                                    lg,
                                    color: lg.warningText,
                                    weight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 13,
                                  color: lg.warningText,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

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
                      hint: isManager ? 'Xem báo cáo →' : 'Tổng hợp hôm nay',
                      onTap: isManager ? () => onNavigate(8) : null,
                    ),
                  ),
                  SizedBox(
                    width: kpiWidth,
                    child: LgMetric(
                      label: 'Đơn bán hôm nay',
                      value: '${data?.summary.todayOrders ?? 0}',
                      icon: Icons.receipt_long_outlined,
                      hint:
                          'Tháng: ${(data?.summary.monthRevenue ?? 0).toVnd()} →',
                      onTap: () => onNavigate(1),
                    ),
                  ),
                  SizedBox(
                    width: kpiWidth,
                    child: LgMetric(
                      label: 'Lô sắp hết hạn',
                      value: '$expiringCount',
                      badgeLabel: expiringCount > 0 ? 'Cần kiểm tra' : 'Ổn định',
                      badgeTone:
                          expiringCount > 0 ? LgTone.warning : LgTone.success,
                      icon: Icons.warning_amber_rounded,
                      hint: expiringCount > 0
                          ? 'Cần kiểm tra FEFO →'
                          : 'Ổn định →',
                      onTap: () => onNavigate(5),
                    ),
                  ),
                  SizedBox(
                    width: kpiWidth,
                    child: LgMetric(
                      label: 'Thuốc tồn kho thấp',
                      value: '$lowStockCount',
                      badgeLabel: lowStockCount > 0 ? 'Sắp hết' : 'Đủ hàng',
                      badgeTone:
                          lowStockCount > 0 ? LgTone.danger : LgTone.success,
                      icon: Icons.inventory_2_outlined,
                      hint: lowStockCount > 0
                          ? 'Dưới 50 đơn vị →'
                          : 'Đủ hàng →',
                      onTap: () => onNavigate(5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Quick Actions Bar
              LgCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Lối tắt vận hành', style: LgText.subhead(lg)),
                    const SizedBox(width: 4),
                    LgButton(
                      label: 'Bán hàng (POS)',
                      icon: Icons.add_shopping_cart_outlined,
                      variant: LgButtonVariant.secondary,
                      onPressed: () => onNavigate(1),
                    ),
                    LgButton(
                      label: 'Lập phiếu nhập',
                      icon: Icons.inventory_2_outlined,
                      variant: LgButtonVariant.secondary,
                      onPressed: () => onNavigate(4),
                    ),
                    LgButton(
                      label: 'Kho & Danh mục thuốc',
                      icon: Icons.science_outlined,
                      variant: LgButtonVariant.secondary,
                      onPressed: () => onNavigate(3),
                    ),
                    LgButton(
                      label: 'Nhà cung cấp',
                      icon: Icons.domain_outlined,
                      variant: LgButtonVariant.secondary,
                      onPressed: () => onNavigate(6),
                    ),
                    if (isManager)
                      LgButton(
                        label: 'Xem báo cáo',
                        icon: Icons.analytics_outlined,
                        variant: LgButtonVariant.secondary,
                        onPressed: () => onNavigate(8),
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
                        expiring: data?.expiringAlerts ?? const [],
                        onViewAll: () => onNavigate(5),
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
                  expiring: data?.expiringAlerts ?? const [],
                  onViewAll: () => onNavigate(5),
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
            minWidth: 620,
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
                width: 90,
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
                width: 118,
                cell: (_, s) => LgBadge(
                  label: s.status == 'COMPLETED'
                      ? 'Hoàn tất'
                      : s.status == 'CANCELLED'
                          ? 'Đã hủy'
                          : 'Chờ xử lý',
                  tone: s.status == 'COMPLETED'
                      ? LgTone.success
                      : s.status == 'CANCELLED'
                          ? LgTone.danger
                          : LgTone.warning,
                ),
              ),
              LgTableColumn(
                header: 'Thanh Toán',
                width: 112,
                cell: (_, s) => LgBadge(
                  label: s.paymentStatus == 'PAID'
                      ? 'Đã trả'
                      : s.paymentStatus == 'REFUNDED'
                          ? 'Hoàn tiền'
                          : 'Chưa trả',
                  tone: s.paymentStatus == 'PAID'
                      ? LgTone.success
                      : LgTone.neutral,
                ),
              ),
              LgTableColumn(
                header: 'Tổng Tiền',
                width: 125,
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
  final List expiring;
  final VoidCallback onViewAll;

  const _AlertsCard({required this.expiring, required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);

    return LgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LgCardHeader(
            title: 'Cảnh báo hạn dùng',
            caption: 'Ưu tiên xử lý FEFO',
            action: LgButton(
              label: 'Xem tất cả (${expiring.length})',
              variant: LgButtonVariant.ghost,
              size: LgButtonSize.xs,
              onPressed: onViewAll,
            ),
          ),
          if (expiring.isEmpty)
            Text(
              'Không có lô thuốc sắp hết hạn trong 90 ngày tới.',
              style: LgText.callout(lg),
            )
          else
            for (int i = 0; i < expiring.take(5).length; i++) ...[
              Builder(
                builder: (_) {
                  final b = expiring[i];
                  final isExpired = b.daysUntilExpiry <= 0;
                  final isDanger = b.daysUntilExpiry <= 30;
                  return InkWell(
                    onTap: onViewAll,
                    borderRadius: LgRadius.controlAll,
                    child: Padding(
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
                                  'Lô ${b.batchNumber} · Tồn ${b.quantity} ${b.baseUnit}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: LgText.subhead(lg),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          LgBadge(
                            label: isExpired
                                ? 'Hết hạn'
                                : '${b.daysUntilExpiry} ngày',
                            tone: isDanger ? LgTone.danger : LgTone.warning,
                            tabular: true,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (i < expiring.take(5).length - 1)
                Divider(height: 1, color: lg.hairline),
            ],
        ],
      ),
    );
  }
}
