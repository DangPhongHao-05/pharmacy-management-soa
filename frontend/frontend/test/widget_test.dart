import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/app/app.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/features/auth/utils/role_utils.dart';
import 'package:frontend/models/customer_model.dart';
import 'package:frontend/models/medicine_model.dart';
import 'package:frontend/models/report_analytics_model.dart';
import 'package:frontend/shared/utils/csv_export.dart';

void main() {
  test('role helpers normalize ROLE_ prefix and check manager', () {
    expect(normalizeRole('role_manager'), 'MANAGER');
    expect(normalizeRole('  STAFF  '), 'STAFF');
    expect(normalizeRole(null), '');
    expect(isManagerRole('ROLE_MANAGER'), isTrue);
    expect(isManagerRole('MANAGER'), isTrue);
    expect(isManagerRole('STAFF'), isFalse);
    expect(roleDisplayLabel('MANAGER'), 'Quản lý');
    expect(roleDisplayLabel('STAFF'), 'Nhân viên');
  });

  test('buildCsvContent outputs UTF-8 BOM and escapes special cells', () {
    final csv = buildCsvContent(
      ['Tên thuốc', 'Ghi chú'],
      [
        ['Paracetamol, 500mg', 'Hộp "lớn"'],
        ['Vitamin C', null],
      ],
    );
    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(
      csv,
      '\uFEFFTên thuốc,Ghi chú\r\n"Paracetamol, 500mg","Hộp ""lớn"""\r\nVitamin C,',
    );
  });

  test('new models parse JSON payloads cleanly', () {
    final med = MedicineCatalogModel.fromJson({
      'id': 1,
      'categoryId': 2,
      'name': 'Paracetamol 500mg',
      'baseUnit': 'Viên',
      'salePrice': 5000,
      'status': 'ACTIVE',
      'imageUrl': 'data:image/png;base64,AAAA',
    });
    expect(med.imageUrl, 'data:image/png;base64,AAAA');

    final cust = CustomerLoyaltyModel.fromJson({
      'id': 'c1',
      'phone': '0901234567',
      'fullName': 'Nguyễn Văn A',
      'zaloLinked': true,
      'totalPoints': 42,
      'createdAt': '2026-12-20T10:00:00Z',
      'updatedAt': '2026-12-21T10:00:00Z',
    });
    expect(cust.zaloLinked, isTrue);
    expect(cust.totalPoints, 42);

    final sales = SalesAnalyticsModel.fromJson({
      'fromDate': '2026-12-01',
      'toDate': '2026-12-26',
      'periodDays': 26,
      'grossRevenue': 100000,
      'totalDiscount': 5000,
      'netRevenue': 95000,
      'previousNetRevenue': 80000,
      'revenueGrowthPct': 18.75,
      'completedOrders': 10,
      'pendingOrders': 1,
      'cancelledOrders': 0,
      'averageOrderValue': 9500,
      'unpaidOrdersCount': 1,
      'unpaidAmount': 10000,
      'loyaltyOrdersCount': 5,
      'loyaltyOrderRatePct': 50,
      'hourlyDistribution': [],
      'paymentBreakdown': [],
      'categoryBreakdown': [],
      'topMedicines': [],
      'staffPerformance': [],
    });
    expect(sales.netRevenue, 95000);
    expect(sales.revenueGrowthPct, 18.75);

    final profit = ProfitAnalyticsModel.fromJson({
      'fromDate': '2026-12-01',
      'toDate': '2026-12-26',
      'periodDays': 26,
      'netRevenue': 100000,
      'cogs': 60000,
      'grossProfit': 40000,
      'grossMarginPct': 40,
      'previousGrossProfit': 30000,
      'grossProfitGrowthPct': 33.3,
      'inventoryValue': 500000,
      'availableInventoryValue': 450000,
      'expiringInventoryValue': 30000,
      'expiredInventoryValue': 20000,
      'recallLossValue': 5000,
      'profitAfterRecallLoss': 35000,
      'paidRevenue': 90000,
      'totalImportSpend': 40000,
      'netCashFlow': 50000,
      'estimatedCostLinesCount': 2,
      'dailySeries': [],
      'topProfitMedicines': [],
      'topMarginMedicines': [],
      'categoryProfit': [],
      'belowCostItems': [],
    });
    expect(profit.grossProfit, 40000);
    expect(profit.estimatedCostLinesCount, 2);
  });

  testWidgets('PharmacyApp renders login and theme toggle cleanly',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.init();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(PharmacyApp(storageService: storage));
    await tester.pumpAndSettle();

    expect(find.text('PharmacySOA'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsWidgets);
    expect(find.text('Đăng ký tài khoản'), findsNothing);
    expect(
      find.text(
        'Tài khoản mới do Quản lý (MANAGER) cấp phát trong mục Nhân viên.',
      ),
      findsOneWidget,
    );

    final toggleBtn = find.byIcon(Icons.dark_mode_outlined);
    expect(toggleBtn, findsOneWidget);
    await tester.tap(toggleBtn);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
  });

  testWidgets('PharmacyApp renders MANAGER navigation on mobile and desktop',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'access_token': 'test-token',
      'user_profile': jsonEncode({
        'id': 1,
        'username': 'admin',
        'fullName': 'Admin',
        'role': 'MANAGER',
        'status': 'ACTIVE',
      }),
    });
    final storage = await StorageService.init();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(PharmacyApp(storageService: storage));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Tổng quan'), findsWidgets);

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('PharmacySOA'), findsWidgets);
    expect(find.text('Bán hàng (POS)'), findsOneWidget);
    expect(find.text('Khách hàng & Điểm'), findsOneWidget);
    expect(find.text('Kho & Thuốc'), findsOneWidget);
    expect(find.text('Nhà cung cấp'), findsOneWidget);
    expect(find.text('Nhân viên'), findsOneWidget);
    expect(find.text('Thống kê & Báo cáo'), findsOneWidget);
    expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
    expect(find.text('Cài đặt hệ thống'), findsOneWidget);
  });

  testWidgets('PharmacyApp hides manager-only nav items for STAFF',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'access_token': 'test-token',
      'user_profile': jsonEncode({
        'id': 2,
        'username': 'staff1',
        'fullName': 'Staff One',
        'role': 'STAFF',
        'status': 'ACTIVE',
      }),
    });
    final storage = await StorageService.init();

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(PharmacyApp(storageService: storage));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Khách hàng & Điểm'), findsOneWidget);
    expect(find.text('Nhà cung cấp'), findsOneWidget);
    expect(find.text('Nhân viên'), findsNothing);
    expect(find.text('Thống kê & Báo cáo'), findsNothing);
  });
}
