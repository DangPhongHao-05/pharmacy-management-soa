import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/app/app.dart';
import 'package:frontend/core/services/storage_service.dart';

void main() {
  testWidgets('PharmacyApp renders login and theme toggle cleanly',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.init();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(PharmacyApp(storageService: storage));
    await tester.pumpAndSettle();

    expect(find.text('PharmaSOA'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsWidgets);
    expect(find.text('Đăng ký tài khoản'), findsOneWidget);

    final toggleBtn = find.byIcon(Icons.dark_mode_outlined);
    expect(toggleBtn, findsOneWidget);
    await tester.tap(toggleBtn);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);
  });

  testWidgets('PharmacyApp renders LgAppShell on mobile and desktop when signed in',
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
    expect(find.text('PharmaSOA'), findsOneWidget);
    expect(find.text('Bán hàng (POS)'), findsOneWidget);
    expect(find.text('Kho & Danh mục thuốc'), findsOneWidget);
    expect(find.text('Nhà cung cấp'), findsOneWidget);
    expect(find.text('Nhân viên'), findsOneWidget);
    expect(find.text('Thống kê & Báo cáo'), findsOneWidget);
  });
}
