import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/network/dio_client.dart';
import '../core/services/storage_service.dart';
import '../data/datasources/core_remote_datasource.dart';
import '../data/datasources/reporting_remote_datasource.dart';
import '../data/datasources/sales_remote_datasource.dart';
import '../data/repositories/core_repository.dart';
import '../data/repositories/reporting_repository.dart';
import '../data/repositories/sales_repository.dart';
import '../features/auth/repositories/auth_repository.dart';
import '../features/auth/services/auth_service.dart';
import '../features/auth/viewmodels/auth_viewmodel.dart';
import '../features/customers/viewmodels/customers_viewmodel.dart';
import '../features/employees/viewmodels/employees_viewmodel.dart';
import '../features/home/repositories/home_repository.dart';
import '../features/home/viewmodels/home_viewmodel.dart';
import '../features/imports/viewmodels/imports_viewmodel.dart';
import '../features/medicines/viewmodels/medicines_viewmodel.dart';
import '../features/notification/repositories/notification_repository.dart';
import '../features/notification/viewmodels/notification_viewmodel.dart';
import '../features/profile/repositories/profile_repository.dart';
import '../features/profile/viewmodels/profile_viewmodel.dart';
import '../features/reports/viewmodels/reports_viewmodel.dart';
import '../features/sales/viewmodels/sales_viewmodel.dart';
import '../features/suppliers/viewmodels/suppliers_viewmodel.dart';
import 'routes/app_router.dart';
import 'theme/app_theme.dart';

class PharmacyApp extends StatefulWidget {
  final StorageService storageService;

  const PharmacyApp({super.key, required this.storageService});

  @override
  State<PharmacyApp> createState() => _PharmacyAppState();
}

class _PharmacyAppState extends State<PharmacyApp> {
  late final ThemeController _themeController;
  late final DioClient _dioClient;
  late final CoreRepository _coreRepository;
  late final SalesRepository _salesRepository;
  late final ReportingRepository _reportingRepository;
  late final AuthRepository _authRepository;

  @override
  void initState() {
    super.initState();
    _themeController = ThemeController()
      ..setThemeMode(widget.storageService.getThemeMode());
    _themeController.addListener(() {
      widget.storageService.saveThemeMode(_themeController.themeMode);
    });

    _dioClient = DioClient(widget.storageService);
    _coreRepository = CoreRepository(CoreRemoteDatasource(_dioClient));
    _salesRepository = SalesRepository(SalesRemoteDatasource(_dioClient));
    _reportingRepository = ReportingRepository(
      ReportingRemoteDatasource(_dioClient),
      _coreRepository,
      _salesRepository,
    );
    _authRepository = AuthRepository(
      AuthService(_dioClient),
      widget.storageService,
    );
  }

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = _authRepository.getSavedUser() != null;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _themeController),
        ChangeNotifierProvider(create: (_) => AuthViewModel(_authRepository)),
        ChangeNotifierProvider(
          create: (_) => HomeViewModel(
            HomeRepository(
              _coreRepository,
              _salesRepository,
              _reportingRepository,
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => MedicinesViewModel(_coreRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => ImportsViewModel(_coreRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => SalesViewModel(
            _salesRepository,
            _coreRepository,
            _authRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => CustomersViewModel(_salesRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => SuppliersViewModel(_coreRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => ReportsViewModel(_reportingRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => EmployeesViewModel(_authRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileViewModel(
            ProfileRepository(widget.storageService),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => NotificationViewModel(
            NotificationRepository(_coreRepository),
          ),
        ),
      ],
      child: Consumer2<ThemeController, AuthViewModel>(
        builder: (context, themeCtrl, authVm, _) {
          return MaterialApp(
            title: 'Quản Lý Nhà Thuốc SOA',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeCtrl.themeMode,
            initialRoute: isLoggedIn ? AppRouter.home : AppRouter.login,
            onGenerateRoute: (settings) => AppRouter.onGenerateRoute(
              settings,
              isAuthenticated: () => authVm.isAuthenticated,
              isManager: () => authVm.isManager,
            ),
          );
        },
      ),
    );
  }
}
