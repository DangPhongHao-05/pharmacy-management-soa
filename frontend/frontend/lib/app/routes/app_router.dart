import 'package:flutter/material.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/customers/views/customers_view.dart';
import '../../features/employees/views/employees_view.dart';
import '../../features/home/views/home_view.dart';
import '../../features/notification/views/notification_view.dart';
import '../../features/reports/views/reports_view.dart';
import '../../features/suppliers/views/suppliers_view.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/lg/lg_widgets.dart';

class AppRouter {
  AppRouter._();

  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String customers = '/customers';
  static const String notifications = '/notifications';
  static const String suppliers = '/suppliers';
  static const String reports = '/reports';
  static const String employees = '/employees';

  static Widget _buildAccessDenied(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: LgCard(
            child: EmptyStateWidget(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Không có quyền truy cập',
              subtitle: message,
              action: LgButton(
                label: 'Về tổng quan',
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context,
                  home,
                  (route) => false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    bool Function()? isAuthenticated,
    bool Function()? isManager,
  }) {
    final authed = isAuthenticated?.call() ?? false;
    final manager = isManager?.call() ?? false;
    final name = settings.name;

    if (authed &&
        (name == login || name == register || name == '/' || name == null)) {
      return MaterialPageRoute(builder: (_) => const HomeView());
    }
    if (!authed &&
        name != login &&
        name != register &&
        name != '/' &&
        name != null) {
      return MaterialPageRoute(builder: (_) => const LoginView());
    }

    switch (name) {
      case login:
      case register:
        return MaterialPageRoute(builder: (_) => const LoginView());
      case home:
        return MaterialPageRoute(builder: (_) => const HomeView());
      case customers:
        return MaterialPageRoute(
          builder: (_) => const CustomersView(standalone: true),
        );
      case notifications:
        return MaterialPageRoute(
          builder: (_) => const NotificationView(standalone: true),
        );
      case suppliers:
        return MaterialPageRoute(
          builder: (_) => const SuppliersView(standalone: true),
        );
      case reports:
        return MaterialPageRoute(
          builder: (ctx) => manager
              ? const ReportsView(standalone: true)
              : _buildAccessDenied(
                  ctx,
                  title: 'Thống kê & Báo cáo',
                  message:
                      'Báo cáo doanh thu và thống kê chỉ dành cho Quản lý (MANAGER).',
                ),
        );
      case employees:
        return MaterialPageRoute(
          builder: (ctx) => manager
              ? const EmployeesView(standalone: true)
              : _buildAccessDenied(
                  ctx,
                  title: 'Nhân viên',
                  message:
                      'Chức năng quản lý nhân viên chỉ dành cho Quản lý (MANAGER).',
                ),
        );
      default:
        return MaterialPageRoute(
          builder: (_) => authed ? const HomeView() : const LoginView(),
        );
    }
  }
}
