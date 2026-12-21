import 'package:flutter/material.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/register_view.dart';
import '../../features/employees/views/employees_view.dart';
import '../../features/home/views/home_view.dart';
import '../../features/notification/views/notification_view.dart';
import '../../features/reports/views/reports_view.dart';
import '../../features/suppliers/views/suppliers_view.dart';

class AppRouter {
  AppRouter._();

  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String notifications = '/notifications';
  static const String suppliers = '/suppliers';
  static const String reports = '/reports';
  static const String employees = '/employees';

  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    bool Function()? isAuthenticated,
  }) {
    final authed = isAuthenticated?.call() ?? false;
    final name = settings.name;

    if (authed && (name == login || name == register || name == '/' || name == null)) {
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
        return MaterialPageRoute(builder: (_) => const LoginView());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterView());
      case home:
        return MaterialPageRoute(builder: (_) => const HomeView());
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
          builder: (_) => const ReportsView(standalone: true),
        );
      case employees:
        return MaterialPageRoute(
          builder: (_) => const EmployeesView(standalone: true),
        );
      default:
        return MaterialPageRoute(
          builder: (_) => authed ? const HomeView() : const LoginView(),
        );
    }
  }
}
