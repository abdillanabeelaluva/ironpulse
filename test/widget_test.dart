import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/services/whatsapp_service.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/ai_assistant/controllers/ai_diet_controller.dart';
import 'package:ironpulse/features/ai_assistant/services/ai_diet_service.dart';
import 'package:ironpulse/features/auth/controllers/auth_controller.dart';
import 'package:ironpulse/features/dashboard/controllers/dashboard_controller.dart';
import 'package:ironpulse/features/members/controllers/member_controller.dart';
import 'package:ironpulse/features/members/controllers/member_detail_controller.dart';
import 'package:ironpulse/features/members/models/member_model.dart';
import 'package:ironpulse/features/members/views/member_detail_screen.dart';
import 'package:ironpulse/features/trainers/controllers/trainer_controller.dart';
import 'package:ironpulse/features/trainers/models/trainer_model.dart';
import 'package:ironpulse/features/trainers/views/trainers_add_edit_screen.dart';
import 'package:ironpulse/features/trainers/views/trainers_directory_screen.dart';
import 'package:ironpulse/main.dart';

void main() {
  setUpAll(() async {
    await Future.wait([
      Hive.openBox<dynamic>(HiveService.settingsBoxName, bytes: Uint8List(0)),
      Hive.openBox<dynamic>(HiveService.membersBoxName, bytes: Uint8List(0)),
      Hive.openBox<dynamic>(HiveService.paymentsBoxName, bytes: Uint8List(0)),
      Hive.openBox<dynamic>(HiveService.trainersBoxName, bytes: Uint8List(0)),
      Hive.openBox<dynamic>(HiveService.attendanceBoxName, bytes: Uint8List(0)),
      Hive.openBox<dynamic>(HiveService.expensesBoxName, bytes: Uint8List(0)),
    ]);
  });

  setUp(() async {
    await Future.wait([
      HiveService.settingsBox.clear(),
      HiveService.membersBox.clear(),
      HiveService.paymentsBox.clear(),
      HiveService.trainersBox.clear(),
    ]);
    // Ensure date-sensitive seasonal auto-detection stays deterministic across existing normal-mode UI tests.
    AppTheme.applySeasonMode(SeasonThemeMode.normal);
  });

  tearDownAll(() async {
    await Hive.close();
  });

  testWidgets('Renders dashboard smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.dashboard));

    expect(find.text('IRON PULSE GYM'), findsOneWidget);
    expect(find.text('0 Active Members • Offline'), findsOneWidget);
    expect(find.text('No fees expiring in the next 3 days'), findsOneWidget);
  });

  testWidgets('Dashboard handles large phone font scaling without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    await tester.pumpWidget(
      const MyApp(initialRoute: AppRoutes.dashboard),
    );

    expect(find.text('Collect'), findsOneWidget);
    expect(find.text('Expiring\nin 3 Days'), findsOneWidget);
    expect(find.text('3-Mo\nRe-Admission'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(tester.getRect(find.text('Add Member')).top, lessThan(300));
    expect(tester.getRect(find.text('Members')).top, greaterThan(700));
  });

  testWidgets('Splash navigates based on isOnboardingDone and setup state', (
    WidgetTester tester,
  ) async {
    expect(await AuthController.checkInitialRoute(), AppRoutes.onboarding);

    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.splash));
    expect(find.text('IRON PULSE GYM'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Manage Your Gym Effortlessly'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await HiveService.setOnboardingDone(true);
    expect(await AuthController.checkInitialRoute(), AppRoutes.gymSetup);

    await tester.pumpWidget(
      MyApp(key: UniqueKey(), initialRoute: AppRoutes.splash),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Gym Setup'), findsOneWidget);
  });

  testWidgets('Onboarding 3 slides progress to Get Started and save Hive flag', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.onboarding));

    expect(find.text('Manage Your Gym Effortlessly'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Never Miss a Fee or Renewal'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('100% Offline & Secure'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(HiveService.isOnboardingDone, isTrue);
    expect(find.text('Gym Setup'), findsOneWidget);
    expect(find.text('Owner Name'), findsOneWidget);
  });

  testWidgets('Onboarding Skip saves flag and simplified Setup saves to Hive', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.onboarding));

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(HiveService.isOnboardingDone, isTrue);
    expect(find.text('Gym Setup'), findsOneWidget);
    expect(
      find.text('3-Month Non-Payment Re-Admission Rule'),
      findsNothing,
    );

    await tester.tap(find.text('Launch Gym Dashboard'));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Owner name is required'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter owner name'),
      'Arjun Nair',
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Launch Gym Dashboard'));
    await tester.pump();

    await tester.tap(find.text('Launch Gym Dashboard'));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(HiveService.isRegistered, isTrue);
    expect(HiveService.ownerName, 'Arjun Nair');
    expect(HiveService.gymName, 'IRON PULSE GYM');
    expect(HiveService.defaultMonthlyRate, 1000.0);
    expect(HiveService.reAdmissionRule, isTrue);
    expect(await AuthController.checkInitialRoute(), AppRoutes.dashboard);
    expect(find.text('Gym Setup'), findsNothing);
    expect(find.text('0 Active Members • Offline'), findsOneWidget);
  });

  testWidgets('Dashboard reflects real Hive data reactively across boxes', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.dashboard));

    // Empty state checks
    expect(find.text('0 Active Members • Offline'), findsOneWidget);
    expect(find.text('12-Mo: ₹0 ›'), findsOneWidget);
    expect(find.text('No fees expiring in the next 3 days'), findsOneWidget);
    expect(find.text('No expired memberships'), findsOneWidget);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final twoDaysLater = today.add(const Duration(days: 2, hours: 18));
    final fiveDaysAgo = today.subtract(const Duration(days: 5));
    final hundredDaysAgo = today.subtract(const Duration(days: 100));

    await HiveService.settingsBox.put('gym_name', 'APEX BARBELL');
    await HiveService.trainersBox.put('TR_1', {
      'id': 'TR_1',
      'name': 'Arjun Verma',
      'status': 'Active',
    });

    await HiveService.membersBox.put('MEM_1', {
      'id': 'MEM_1',
      'name': 'Rohan Kulkarni',
      'phone': '9876543210',
      'planType': 'Monthly',
      'totalFee': 1000.0,
      'amountPaid': 400.0,
      'balanceDue': 600.0,
      'expiryDate': twoDaysLater.toIso8601String(),
      'nextDueDate': twoDaysLater.toIso8601String(),
      'hasPersonalTrainer': true,
      'status': 'Active',
    });
    await HiveService.membersBox.put('MEM_2', {
      'id': 'MEM_2',
      'name': 'Ananya Sharma',
      'phone': '9876500001',
      'planType': 'Quarterly',
      'totalFee': 3000.0,
      'amountPaid': 2500.0,
      'balanceDue': 500.0,
      'expiryDate': fiveDaysAgo.toIso8601String(),
      'nextDueDate': fiveDaysAgo.toIso8601String(),
      'status': 'Active',
    });
    await HiveService.membersBox.put('MEM_3', {
      'id': 'MEM_3',
      'name': 'Vikram Nair',
      'phone': '9876500002',
      'planType': 'Monthly',
      'balanceDue': 0.0,
      'expiryDate': hundredDaysAgo.toIso8601String(),
      'nextDueDate': hundredDaysAgo.toIso8601String(),
      'status': 'Active',
    });
    await HiveService.membersBox.put('MEM_4', {
      'id': 'MEM_4',
      'name': 'Removed User',
      'phone': '9876500003',
      'balanceDue': 999.0,
      'expiryDate': fiveDaysAgo.toIso8601String(),
      'status': 'Removed',
    });

    final lastMonth = DateTime(now.year, now.month - 1, 10);
    final sixMonthsAgo = DateTime(now.year, now.month - 6, 10);
    final fifteenMonthsAgo = DateTime(now.year, now.month - 15, 10);
    await HiveService.paymentsBox.put('PAY_1', {
      'id': 'PAY_1',
      'amount': 2000.0,
      'date': now.toIso8601String(),
    });
    await HiveService.paymentsBox.put('PAY_2', {
      'id': 'PAY_2',
      'amount': 1500.0,
      'date': lastMonth.toIso8601String(),
    });
    await HiveService.paymentsBox.put('PAY_3', {
      'id': 'PAY_3',
      'amount': 3000.0,
      'date': sixMonthsAgo.toIso8601String(),
    });
    await HiveService.paymentsBox.put('PAY_OLD', {
      'id': 'PAY_OLD',
      'amount': 9000.0,
      'date': fifteenMonthsAgo.toIso8601String(),
    });

    await tester.pumpAndSettle();

    expect(find.text('APEX BARBELL'), findsOneWidget);
    expect(find.text('3 Active / 4 Total • 1 Trainers'), findsOneWidget);
    expect(find.text('₹1,100'), findsOneWidget);
    expect(find.text('₹2,000'), findsOneWidget);
    expect(find.text('₹1,500'), findsOneWidget);
    expect(find.text('12-Mo: ₹6,500 ›'), findsOneWidget);
    expect(find.text('Rohan Kulkarni'), findsOneWidget);
    expect(find.text('Monthly • PT • 2 Days Left'), findsOneWidget);
    // Lazy SliverList-il viewport-inu thazhe ulla card-ine visibility-ilekk scroll cheyyunnu.
    await tester.scrollUntilVisible(find.text('Ananya Sharma'), 120);
    await tester.pumpAndSettle();
    expect(find.text('Ananya Sharma'), findsOneWidget);
    expect(find.text('Quarterly • Expired 5 Days Ago'), findsOneWidget);
    expect(find.text('No fees expiring in the next 3 days'), findsNothing);
    expect(find.text('No expired memberships'), findsNothing);
  });

  testWidgets(
      'Dashboard calculates this month revenue from member amountPaid when paymentsBox has no matching entry',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.dashboard));

    final now = DateTime.now();
    await HiveService.membersBox.put('MEM_DIRECT', {
      'id': 'MEM_DIRECT',
      'name': 'Kiran Das',
      'phone': '9999999999',
      'amountPaid': 1250.0,
      'balanceDue': 0.0,
      'joinDate': now.toIso8601String(),
      'expiryDate': now.add(const Duration(days: 20)).toIso8601String(),
      'status': 'Active',
    });

    await tester.pumpAndSettle();

    expect(find.text('₹1,250'), findsOneWidget);
    expect(find.text('12-Mo: ₹1,250 ›'), findsOneWidget);
  });

  testWidgets(
      'MembersDirectoryScreen renders empty state, live Hive records, search, filters, soft-delete, and restore',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.membersList));

    expect(find.text('Members Directory'), findsOneWidget);
    expect(find.text('0 PT • 0 Normal (0 Total)'), findsOneWidget);
    expect(find.text('PT Members (0)'), findsOneWidget);
    expect(find.text('Normal (0)'), findsOneWidget);
    expect(find.text('No member added'), findsOneWidget);
    expect(find.text('No Data'), findsOneWidget);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final ptActive = MemberModel(
      id: 'M_PT_1',
      name: 'Arjun Menon',
      phone: '+91 98204 51129',
      planMonths: 6,
      planName: '6 Months Pro',
      totalFee: 6000,
      amountPaid: 6000,
      balanceDue: 0,
      joinDate: today,
      expiryDate: today.add(const Duration(days: 20)),
      isPersonalTraining: true,
      assignedTrainer: 'Arjun V.',
      status: 'Active',
    );
    final ptExpiring = MemberModel(
      id: 'M_PT_2',
      name: 'Ananya Sharma',
      phone: '+91 98451 22310',
      planMonths: 3,
      planName: '3 Months Strength',
      totalFee: 3000,
      amountPaid: 2000,
      balanceDue: 1000,
      joinDate: today,
      expiryDate: today.add(const Duration(days: 2)),
      isPersonalTraining: true,
      assignedTrainer: 'Rohan K.',
      status: 'Active',
    );
    final ptExpired = MemberModel(
      id: 'M_PT_3',
      name: 'Vikram Nair',
      phone: '+91 97441 88920',
      planMonths: 1,
      planName: '1 Month Standard',
      totalFee: 1000,
      amountPaid: 1000,
      balanceDue: 0,
      joinDate: today.subtract(const Duration(days: 35)),
      expiryDate: today.subtract(const Duration(days: 4)),
      isPersonalTraining: true,
      assignedTrainer: 'Arjun V.',
      status: 'Active',
    );
    final normalToday = MemberModel(
      id: 'M_N_1',
      name: 'Kiran Das',
      phone: '+91 99610 77832',
      planMonths: 1,
      planName: '1 Month Standard',
      totalFee: 1000,
      amountPaid: 500,
      balanceDue: 500,
      joinDate: today,
      expiryDate: today,
      isPersonalTraining: false,
      status: 'Active',
    );

    await HiveService.membersBox.putAll({
      ptActive.id: ptActive.toMap(),
      ptExpiring.id: ptExpiring.toMap(),
      ptExpired.id: ptExpired.toMap(),
      normalToday.id: normalToday.toMap(),
    });
    await tester.pumpAndSettle();

    expect(find.text('3 PT • 1 Normal (4 Total)'), findsOneWidget);
    expect(find.text('PT Members (3)'), findsOneWidget);
    expect(find.text('Normal (1)'), findsOneWidget);
    expect(find.text('Arjun Menon'), findsOneWidget);
    expect(find.text('6 Months Pro • PT (Arjun V.)'), findsOneWidget);
    expect(find.text('AM'), findsOneWidget);
    expect(find.text('2d Left'), findsOneWidget);
    expect(find.text('Expired'), findsWidgets);

    // Filter pill check: Expiring 3 Days and Pending Dues on PT tab.
    await tester.ensureVisible(find.text('Expiring 3 Days'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expiring 3 Days'));
    await tester.pumpAndSettle();
    expect(find.text('Ananya Sharma'), findsOneWidget);
    expect(find.text('Arjun Menon'), findsNothing);

    await tester.ensureVisible(find.text('Pending Dues'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pending Dues'));
    await tester.pumpAndSettle();
    expect(find.text('Ananya Sharma'), findsOneWidget);
    expect(find.text('Arjun Menon'), findsNothing);
    expect(find.text('Vikram Nair'), findsNothing);

    await tester.ensureVisible(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    // Live search ignores spaces on phone number, and shows "No members found" on non-empty tab mismatch.
    await tester.enterText(find.byType(TextField), '9820451129');
    await tester.pumpAndSettle();
    expect(find.text('Arjun Menon'), findsOneWidget);
    expect(find.text('Ananya Sharma'), findsNothing);

    await tester.enterText(find.byType(TextField), 'unknown member xyz');
    await tester.pumpAndSettle();
    expect(find.text('No members found'), findsOneWidget);
    expect(find.text('No member added'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    // Slide horizontally to Normal tab, then slide back to PT tab, then tap Normal tab.
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Kiran Das'), findsOneWidget);
    expect(
      find.text('Search normal members by name or phone...'),
      findsOneWidget,
    );

    await tester.drag(find.byType(PageView), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Arjun Menon'), findsOneWidget);

    // Switch to Normal tab via tab tap.
    await tester.tap(find.text('Normal (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Kiran Das'), findsOneWidget);
    expect(find.text('1 Month Standard • Normal'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    // Long-press soft delete with Undo, then soft delete again and restore in RemovedMembersScreen.
    await tester.longPress(find.text('Kiran Das'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.text('3 PT • 0 Normal (3 Total)'), findsOneWidget);
    expect(find.text('No member added'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('3 PT • 1 Normal (4 Total)'), findsOneWidget);
    expect(find.text('Kiran Das'), findsOneWidget);

    // Soft-delete again and open RemovedMembersScreen to test Restore & Delete.
    await tester.longPress(find.text('Kiran Das'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    expect(find.text('Removed Members'), findsOneWidget);
    expect(find.text('Kiran Das'), findsOneWidget);

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    expect(find.text('No removed members'), findsOneWidget);

    final restoredMap = HiveService.membersBox.get('M_N_1') as Map;
    expect(restoredMap['status'], 'Active');

    // Back to Directory, soft-delete again, then test permanent Delete.
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Kiran Das'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Permanent Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(HiveService.membersBox.containsKey('M_N_1'), isFalse);
    expect(find.text('No removed members'), findsOneWidget);
  });

  testWidgets(
      'Edit Member auto-fills fields, confirms via ConfirmDialog, and overwrites existing Hive record',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final expiry = now.add(const Duration(days: 60));
    await HiveService.membersBox.put('M_EDIT_1', {
      'id': 'M_EDIT_1',
      'name': 'Arjun Menon',
      'phone': '+91 98204 51129',
      'weight': 74.0,
      'height': 176.0,
      'bloodGroup': 'O+',
      'allergies': 'Dust',
      'injuryHistory': 'Knee',
      'fitnessGoal': 'Fat Loss',
      'planMonths': 3,
      'planName': '3 Months Standard — ₹3000',
      'totalFee': 3000.0,
      'amountPaid': 1000.0,
      'balanceDue': 2000.0,
      'paymentMode': 'UPI / GPay',
      'joinDate': now.toIso8601String(),
      'expiryDate': expiry.toIso8601String(),
      'nextDueDate': expiry.toIso8601String(),
      'isPersonalTraining': true,
      'hasPersonalTrainer': true,
      'assignedTrainer': 'Arjun V.',
      'status': 'Active',
      'weightHistory': [
        {'weight': 76.0, 'date': '2026-11-01'},
      ],
    });

    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.membersList));
    await tester.pumpAndSettle();

    expect(find.text('Arjun Menon'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Edit Member'), findsOneWidget);
    expect(find.text('Update Member'), findsOneWidget);
    expect(find.text('Arjun Menon'), findsOneWidget);
    expect(find.text('+91 98204 51129'), findsOneWidget);
    expect(find.text('74'), findsOneWidget);
    expect(find.text('176'), findsOneWidget);
    expect(find.text('Dust'), findsOneWidget);
    expect(find.text('Knee'), findsOneWidget);
    expect(find.text('1000'), findsOneWidget);
    expect(find.text('3 Months Standard — ₹3000'), findsOneWidget);
    expect(find.text('₹2000'), findsOneWidget);
    expect(find.text('Arjun V.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter member name'),
      'Arjun M. Updated',
    );
    await tester.pump();

    await tester.ensureVisible(
      find.widgetWithText(TextFormField, '0').last,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '0').last,
      '1500',
    );
    await tester.pumpAndSettle();
    expect(find.text('₹1500'), findsOneWidget);

    await tester.ensureVisible(find.text('Update Member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update Member'));
    await tester.pumpAndSettle();

    expect(find.text('Update Member?'), findsOneWidget);
    expect(
      find.text(
        'Save new details for Arjun M. Updated? Previous details will be overwritten.',
      ),
      findsOneWidget,
    );

    // Cancelling should NOT overwrite Hive record.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(
      (HiveService.membersBox.get('M_EDIT_1') as Map)['name'],
      'Arjun Menon',
    );

    // Confirm update.
    await tester.tap(find.text('Update Member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(HiveService.membersBox.length, 1);
    final updated = HiveService.membersBox.get('M_EDIT_1') as Map;
    expect(updated['id'], 'M_EDIT_1');
    expect(updated['name'], 'Arjun M. Updated');
    expect(updated['amountPaid'], 1500.0);
    expect(updated['balanceDue'], 1500.0);
    expect(updated['status'], 'Active');
    expect(updated['weightHistory'], [
      {'weight': 76.0, 'date': '2026-11-01'},
    ]);

    expect(find.text('Members Directory'), findsOneWidget);
    expect(find.text('Arjun M. Updated'), findsOneWidget);
    expect(find.text('Member details updated'), findsOneWidget);
  });

  testWidgets(
      'MemberDetailScreen renders empty placeholders when memberId is null',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.memberDetail));
    await tester.pumpAndSettle();

    expect(find.text('Member Profile'), findsOneWidget);
    expect(find.text('IRON PULSE GYM • ID #--'), findsOneWidget);
    expect(find.text('Member Name'), findsOneWidget);
    expect(find.text('Status • Expiry not set'), findsOneWidget);
    expect(find.text('Not assigned'), findsOneWidget);
    expect(find.text('-- • Not calculated'), findsOneWidget);
    expect(find.text('0 Entries'), findsOneWidget);
    expect(find.text('No payment records yet'), findsOneWidget);
    expect(find.text('Before • -- kg'), findsOneWidget);
    expect(find.text('After • -- kg'), findsOneWidget);
  });

  testWidgets(
      'MemberDetailScreen connects to Hive for BMI updates, AI fallback diet, payment history, notes, and raw-safe soft delete',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    await HiveService.trainersBox.put('TR_DET', {
      'id': 'TR_DET',
      'name': 'Arjun Verma',
      'shiftTiming': '06:00 AM',
      'status': 'Active',
    });
    await HiveService.membersBox.put('M_DET_1', {
      'id': 'M_DET_1',
      'name': 'Rohan Kulkarni',
      'phone': '+91 98204 51129',
      'weight': 76.0,
      'height': 180.0,
      'startWeight': 80.0,
      'bloodGroup': 'O+',
      'allergies': 'Peanuts',
      'injuryHistory': 'Knee strain',
      'fitnessGoal': 'Fat Loss',
      'planMonths': 1,
      'planName': '1 Month Standard',
      'totalFee': 1000.0,
      'amountPaid': 1000.0,
      'balanceDue': 0.0,
      'joinDate': now.toIso8601String(),
      'expiryDate': now.add(const Duration(days: 20)).toIso8601String(),
      'isPersonalTraining': true,
      'assignedTrainer': 'Arjun Verma',
      'status': 'Active',
      'dietSuggestion': 'Indian food',
      'dietPlan': {
        'targetSummary': 'Around 2,100 kcal • 140g protein',
        'breakfast': 'Oats with milk and eggs',
        'lunch': '2 rotis, dal, and salad',
        'dinner': 'Grilled paneer and veggies',
      },
    });
    await HiveService.paymentsBox.put('PAY_DET_1', {
      'id': 'PAY_DET_1',
      'memberId': 'M_DET_1',
      'amount': 1000.0,
      'paymentMode': 'UPI',
      'planMonths': 1,
      'type': 'New Admission',
      'date': now.toIso8601String(),
    });

    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.membersList));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rohan Kulkarni'));
    await tester.pumpAndSettle();

    expect(find.text('Member Profile'), findsOneWidget);
    expect(find.text('Rohan Kulkarni'), findsOneWidget);
    expect(find.text('+91 98204 51129'), findsOneWidget);
    expect(find.text('Arjun Verma (PT)'), findsOneWidget);
    expect(find.text('06:00 AM'), findsOneWidget);
    expect(find.text('80 kg'), findsOneWidget);
    expect(find.text('-4 kg'), findsOneWidget);
    expect(find.text('76 kg'), findsOneWidget);
    expect(find.text('180 cm'), findsOneWidget);
    expect(find.text('23.5 • Normal'), findsOneWidget);
    expect(find.text('Fat Loss'), findsOneWidget);
    expect(find.text('O+'), findsOneWidget);
    expect(find.text('Peanuts'), findsOneWidget);
    expect(find.text('Knee strain'), findsOneWidget);
    expect(find.text('1 Entry'), findsOneWidget);
    expect(find.text('₹1,000'), findsOneWidget);
    expect(find.text('Before • 80 kg'), findsOneWidget);
    expect(find.text('After • 76 kg'), findsOneWidget);

    // Update Weight & Height -> automatic BMI recalculation & weightHistory append.
    await tester.ensureVisible(find.text('Update'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'e.g. 76'),
      '74',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('74 kg'), findsOneWidget);
    expect(find.text('-6 kg'), findsOneWidget);
    expect(find.text('22.8 • Normal'), findsOneWidget);

    // Without API key, online-only AI shows error message and keeps existing dietPlan intact.
    await tester.ensureVisible(find.text('Generate AI Diet Plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate AI Diet Plan'));
    await tester.pumpAndSettle();

    expect(find.text('Fallback'), findsNothing);
    expect(find.text('AI not configured'), findsOneWidget);
    final rawAfterError = HiveService.membersBox.get('M_DET_1') as Map;
    expect(rawAfterError['dietPlan'], isA<Map>());
    expect(rawAfterError['dietSuggestion'], 'Indian food');
    expect((rawAfterError['weightHistory'] as List).length, 1);

    final dietCtrl = AiDietController();
    final waUri = dietCtrl.buildWhatsAppUri(
      phone: '+91 98204 51129',
      memberName: 'Rohan Kulkarni',
      weight: 74,
      fitnessGoal: 'Fat Loss',
      dietPlan: const <String, dynamic>{
        'targetSummary': 'Around 2,100 kcal • 140g protein',
        'breakfast': 'Oats with curd',
        'lunch': 'Dal and rotis',
        'dinner': 'Grilled paneer and veggies',
      },
    );
    expect(waUri.scheme, 'https');
    expect(waUri.host, 'wa.me');
    expect(waUri.path, '/919820451129');
    expect(waUri.queryParameters['text'], contains('Breakfast'));
    dietCtrl.dispose();

    // Update Transformation & Diet Note.
    await tester.ensureVisible(
      find.text('No diet or transformation notes added yet.'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('No diet or transformation notes added yet.'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Enter workout split, hydration, or transformation note...',
      ),
      '4L water daily • 5 day split',
    );
    await tester.tap(find.text('Save Note'));
    await tester.pumpAndSettle();
    expect(find.text('4L water daily • 5 day split'), findsOneWidget);

    // Soft-delete member -> moves to Removed and preserves extra raw keys.
    await tester.ensureVisible(find.text('Manually Remove Member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manually Remove Member'));
    await tester.pumpAndSettle();

    expect(find.text('Remove Member?'), findsOneWidget);
    await tester.tap(find.text('Confirm Remove'));
    await tester.pumpAndSettle();

    expect(find.text('Members Directory'), findsOneWidget);
    final rawAfterRemove = HiveService.membersBox.get('M_DET_1') as Map;
    expect(rawAfterRemove['status'], 'Removed');
    expect(rawAfterRemove['dietSuggestion'], 'Indian food');
    expect(rawAfterRemove['dietPlan'], isA<Map>());
    expect(rawAfterRemove['weightHistory'], isA<List>());
    expect(
      rawAfterRemove['transformationNote'],
      '4L water daily • 5 day split',
    );
  });

  testWidgets(
      'Navigation, PageView swipes, onGenerateRoute, modals, and Splash lock avoid lifecycle assertions',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await HiveService.setOnboardingDone(true);
    await HiveService.saveGymSetup(
      gymName: 'IRON PULSE GYM',
      ownerName: 'Nabeel',
      monthlyRate: 1000,
      isLockEnabled: false,
    );

    final now = DateTime.now();
    await HiveService.membersBox.put('M_DIAG_1', {
      'id': 'M_DIAG_1',
      'name': 'Arjun Menon',
      'phone': '+91 98204 51129',
      'weight': 76.0,
      'height': 180.0,
      'planMonths': 3,
      'planName': '3 Months Standard',
      'totalFee': 3000.0,
      'amountPaid': 3000.0,
      'balanceDue': 0.0,
      'paymentMode': 'UPI / GPay',
      'joinDate': now.toIso8601String(),
      'expiryDate': now.add(const Duration(days: 30)).toIso8601String(),
      'isPersonalTraining': true,
      'assignedTrainer': 'Vikram',
      'status': 'Active',
    });
    await HiveService.membersBox.put('M_DIAG_2', {
      'id': 'M_DIAG_2',
      'name': 'Kiran Das',
      'phone': '+91 98950 11223',
      'weight': 70.0,
      'height': 175.0,
      'planMonths': 1,
      'planName': '1 Month Standard',
      'totalFee': 1000.0,
      'amountPaid': 1000.0,
      'balanceDue': 0.0,
      'joinDate': now.toIso8601String(),
      'expiryDate': now.add(const Duration(days: 15)).toIso8601String(),
      'isPersonalTraining': false,
      'status': 'Active',
    });

    // Flow 1: Splash -> Dashboard -> FAB sheet popAndPushNamed -> Back.
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.splash));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('IRON PULSE GYM'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gym Member'));
    await tester.pumpAndSettle();
    expect(find.text('Add Gym Member'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('IRON PULSE GYM'), findsOneWidget);

    // Flow 2: Dashboard -> MembersDirectory -> swipe PageView -> MemberDetail -> Edit -> Update -> Back -> Back.
    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();
    expect(find.text('Members Directory'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Kiran Das'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Arjun Menon'), findsOneWidget);

    await tester.tap(find.text('Arjun Menon'));
    await tester.pumpAndSettle();
    expect(find.text('Member Profile'), findsOneWidget);

    // Edit from MemberDetailScreen.
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('Edit Member'), findsOneWidget);

    await tester.ensureVisible(find.text('Update Member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update Member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    expect(find.text('Member Profile'), findsOneWidget);

    // Pop MemberDetail -> Pop MembersDirectory -> back to Dashboard.
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Members Directory'), findsOneWidget);

    // Swipe while popping & mid-animation pop.
    await tester.tap(find.text('Normal (1)'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('IRON PULSE GYM'), findsOneWidget);

    // Hot reload (reassembleApplication) on Dashboard, MembersDirectory, MemberDetail, AddMember.
    Future<void> hotReload() async {
      final f = tester.binding.reassembleApplication();
      await tester.pump();
      await f;
      await tester.pumpAndSettle();
    }

    await hotReload();

    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();
    await hotReload();

    await tester.tap(find.text('Arjun Menon'));
    await tester.pumpAndSettle();
    await hotReload();

    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    await hotReload();

    // System back (handlePopRoute) all the way back to Dashboard.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('IRON PULSE GYM'), findsOneWidget);

    // Flow 3: Directory scrolled + SnackBar active + pop, plus MediaQuery viewInsets change on Detail & Edit.
    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Arjun Menon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('IRON PULSE GYM'), findsOneWidget);

    // Restore member, open MemberDetail, trigger viewInsets change while on Detail and Edit with DropdownButton.
    final restored = Map<String, dynamic>.from(
      HiveService.membersBox.get('M_DIAG_1') as Map,
    )..['status'] = 'Active';
    await HiveService.membersBox.put('M_DIAG_1', restored);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arjun Menon'));
    await tester.pumpAndSettle();

    // Simulate keyboard opening/closing (MediaQuery viewInsets change -> _ModalScope didChangeDependencies).
    tester.view.viewInsets = const FakeViewPadding(bottom: 800);
    await tester.pump();
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();

    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 800);
    await tester.pump();
    await tester.ensureVisible(find.text('3 Months Standard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 Months Standard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 Month Standard — ₹1000').last);
    await tester.pumpAndSettle();
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('IRON PULSE GYM'), findsOneWidget);

    // Flow 4: Hot reload while modal dialog/sheet/dropdown are open.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await hotReload();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Flow 5: Scrollable MembersDirectory KeepAlive switching empty <-> list + hot reload.
    for (int i = 0; i < 10; i++) {
      await HiveService.membersBox.put('M_SCROLL_PT_$i', {
        'id': 'M_SCROLL_PT_$i',
        'name': 'PT Scroll $i',
        'phone': '980000000$i',
        'planMonths': 1,
        'planName': '1 Month',
        'totalFee': 1000.0,
        'amountPaid': 1000.0,
        'balanceDue': 0.0,
        'joinDate': now.toIso8601String(),
        'expiryDate': now.add(const Duration(days: 15)).toIso8601String(),
        'isPersonalTraining': true,
        'status': 'Active',
      });
      await HiveService.membersBox.put('M_SCROLL_N_$i', {
        'id': 'M_SCROLL_N_$i',
        'name': 'Normal Scroll $i',
        'phone': '970000000$i',
        'planMonths': 1,
        'planName': '1 Month',
        'totalFee': 1000.0,
        'amountPaid': 1000.0,
        'balanceDue': 0.0,
        'joinDate': now.toIso8601String(),
        'expiryDate': now.add(const Duration(days: 15)).toIso8601String(),
        'isPersonalTraining': false,
        'status': 'Active',
      });
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();

    // Scroll Tab 0 down, swipe to Tab 1, scroll Tab 1 down, filter to empty, clear filter, hot reload, pop.
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ZZZZZZ_NONE');
    await tester.pumpAndSettle();
    await hotReload();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('IRON PULSE GYM'), findsOneWidget);

    // Clear any lingering SnackBar before navigating to MemberDetail.
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold))).clearSnackBars();
    await tester.pumpAndSettle();

    // Flow 6: Directory (with KeepAlive tabs) -> MemberDetail -> Confirm Remove -> pop -> pop back to Dashboard.
    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(400, 0));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Arjun Menon'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Manually Remove Member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manually Remove Member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Members Directory'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('IRON PULSE GYM'), findsOneWidget);

    // Flow 7: Splash with isLockEnabled=true + LocalAuthentication mock + lifecycle transitions.
    await HiveService.setLockEnabled(true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/local_auth'),
      (call) async {
        if (call.method == 'isDeviceSupported' ||
            call.method == 'deviceSupportsBiometrics') {
          return true;
        }
        if (call.method == 'authenticate') {
          return true;
        }
        return null;
      },
    );
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/local_auth'),
        null,
      );
    });

    await tester.pumpWidget(
      MyApp(key: UniqueKey(), initialRoute: AppRoutes.splash),
    );
    await tester.pump(const Duration(seconds: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('IRON PULSE GYM'), findsOneWidget);
  });

  test('AiDietController ignores async completion safely after dispose', () async {
    await HiveService.membersBox.put('M_ASYNC_1', {
      'id': 'M_ASYNC_1',
      'name': 'Rohan',
      'weight': 75.0,
      'height': 175.0,
      'fitnessGoal': 'Fat Loss',
      'isPersonalTraining': false,
    });

    final completer = Completer<Map<String, dynamic>>();
    final controller = AiDietController(
      dietService: _DelayedAiDietService(completer.future),
    );

    final pending = controller.generateAndSaveDiet('M_ASYNC_1');
    expect(controller.isGenerating, isTrue);

    controller.dispose();
    completer.complete({
      'targetSummary': 'Simple meals',
      'breakfast': 'Oats',
      'lunch': 'Dal and roti',
      'dinner': 'Paneer',
      'isFallback': false,
    });

    await pending;
    expect(controller.isGenerating, isFalse);
  });

  test('AiDietController surfaces No internet and preserves existing dietPlan without fallback',
      () async {
    await HiveService.membersBox.put('M_NET_1', {
      'id': 'M_NET_1',
      'name': 'Arjun',
      'weight': 76.0,
      'height': 178.0,
      'fitnessGoal': 'Fat Loss',
      'isPersonalTraining': true,
      'dietSuggestion': 'Pure veg',
      'dietPlan': {
        'targetSummary': 'Existing summary',
        'breakfast': 'Existing oats',
        'lunch': 'Existing dal',
        'dinner': 'Existing paneer',
      },
    });

    final failingController = AiDietController(
      dietService: _ThrowingAiDietService(const SocketException('No host')),
    );
    await failingController.generateAndSaveDiet(
      'M_NET_1',
      suggestion: 'Vegan',
    );
    expect(failingController.errorMessage, 'No internet');

    // Existing dietPlan and raw keys remain untouched on network error.
    final storedAfterError = HiveService.membersBox.get('M_NET_1') as Map;
    expect(
      (storedAfterError['dietPlan'] as Map)['breakfast'],
      'Existing oats',
    );
    expect(storedAfterError['dietSuggestion'], 'Pure veg');
    failingController.dispose();

    // Online success saves both dietSuggestion & dietPlan while preserving raw keys.
    String? capturedSuggestion;
    String? capturedLanguage;
    final successController = AiDietController(
      dietService: _CapturingAiDietService((suggestion, preferredLanguage) {
        capturedSuggestion = suggestion;
        capturedLanguage = preferredLanguage;
        return {
          'targetSummary': '2,100 kcal • 130g protein',
          'breakfast': 'Tofu scramble and oats',
          'lunch': 'Rajma rice and salad',
          'dinner': 'Soya stir fry and chapati',
          'generatedAt': DateTime.now().toIso8601String(),
        };
      }),
    );
    await successController.generateAndSaveDiet(
      'M_NET_1',
      suggestion: 'Vegan Indian food',
      preferredLanguage: 'Manglish',
    );
    expect(successController.errorMessage, isNull);
    expect(capturedSuggestion, 'Vegan Indian food');
    expect(capturedLanguage, 'Manglish');
    final storedAfterSuccess = HiveService.membersBox.get('M_NET_1') as Map;
    expect(storedAfterSuccess['dietSuggestion'], 'Vegan Indian food');
    expect(storedAfterSuccess['dietLanguage'], 'Manglish');
    expect(
      (storedAfterSuccess['dietPlan'] as Map)['breakfast'],
      'Tofu scramble and oats',
    );
    successController.dispose();
  });

  testWidgets('AiDietCard displays suggestion field, saves dietSuggestion, and shows No internet box on failure',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    await HiveService.membersBox.put('M_AI_UI_1', {
      'id': 'M_AI_UI_1',
      'name': 'Kavya Nair',
      'phone': '+91 98450 22110',
      'weight': 60.0,
      'height': 165.0,
      'fitnessGoal': 'General Fitness',
      'planMonths': 1,
      'planName': '1 Month Standard',
      'totalFee': 1000.0,
      'amountPaid': 1000.0,
      'balanceDue': 0.0,
      'joinDate': now.toIso8601String(),
      'expiryDate': now.add(const Duration(days: 20)).toIso8601String(),
      'isPersonalTraining': false,
      'status': 'Active',
    });

    final offlineDietCtrl = AiDietController(
      dietService: _ThrowingAiDietService(const SocketException('Offline')),
    );
    addTearDown(offlineDietCtrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: MemberDetailScreen(
          memberId: 'M_AI_UI_1',
          dietController: offlineDietCtrl,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI Suggestion (Optional)'), findsOneWidget);
    await tester.ensureVisible(find.text('Generate AI Diet Plan'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(
        TextField,
        'e.g. Indian food, Non-veg, Pure veg, Vegan...',
      ),
      'Pure veg South Indian',
    );
    await tester.tap(find.text('Generate AI Diet Plan'));
    await tester.pumpAndSettle();

    expect(find.text('No internet'), findsOneWidget);
    expect(find.text('Fallback'), findsNothing);

    final onlineDietCtrl = AiDietController(
      dietService: _CapturingAiDietService((suggestion, preferredLanguage) => {
            'targetSummary':
                'Balanced South Indian meals ($suggestion · $preferredLanguage)',
            'breakfast': 'Idli with sambar and paneer bhurji',
            'lunch': 'Brown rice, dal, curd, and veg thoran',
            'dinner': '2 chapatis and grilled paneer',
            'generatedAt': DateTime.now().toIso8601String(),
          }),
    );
    addTearDown(onlineDietCtrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: MemberDetailScreen(
          memberId: 'M_AI_UI_1',
          dietController: onlineDietCtrl,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Generate AI Diet Plan'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(
        TextField,
        'e.g. Indian food, Non-veg, Pure veg, Vegan...',
      ),
      'Pure veg South Indian',
    );
    await tester.tap(find.text('Generate AI Diet Plan'));
    await tester.pumpAndSettle();

    expect(find.text('AI Plan'), findsOneWidget);
    expect(find.text('Idli with sambar and paneer bhurji'), findsOneWidget);
    expect(
      (HiveService.membersBox.get('M_AI_UI_1') as Map)['dietSuggestion'],
      'Pure veg South Indian',
    );
  });

  test('AiDietService maps network, 503, quota, key, and unknown errors without leaking raw JSON', () {
    expect(
      AiDietService.mapErrorMessage(const SocketException('No route')),
      'No internet',
    );
    expect(
      AiDietService.mapErrorMessage(TimeoutException('Timed out')),
      'No internet',
    );
    expect(
      AiDietService.mapErrorMessage(
        Exception('ClientException: Failed host lookup: generativelanguage.googleapis.com'),
      ),
      'No internet',
    );
    expect(
      AiDietService.mapErrorMessage(
        Exception('Server Error [503]: {"error":{"code":503,"status":"UNAVAILABLE"}}'),
      ),
      'Server is busy right now. Please try again in a few seconds.',
    );
    expect(
      AiDietService.mapErrorMessage(Exception('HTTP 429 quota exceeded')),
      'AI limit reached. Please try again later.',
    );
    expect(
      AiDietService.mapErrorMessage(Exception('API_KEY_INVALID 403')),
      'AI key invalid or not configured.',
    );
    expect(
      AiDietService.mapErrorMessage(Exception('Unexpected response payload')),
      'Could not generate diet plan. Please try again.',
    );
  });

  testWidgets('AiDietCard typed preferred language forwards to service, saves dietLanguage in Hive, prefills on reopen, and encodes WhatsApp URI cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    await HiveService.membersBox.put('M_LANG_1', {
      'id': 'M_LANG_1',
      'name': 'Nabeel K',
      'phone': '+91 98765 43210',
      'weight': 78.0,
      'height': 175.0,
      'fitnessGoal': 'Fat Loss',
      'planMonths': 1,
      'planName': '1 Month Standard',
      'totalFee': 1000.0,
      'amountPaid': 1000.0,
      'balanceDue': 0.0,
      'joinDate': now.toIso8601String(),
      'expiryDate': now.add(const Duration(days: 20)).toIso8601String(),
      'isPersonalTraining': false,
      'status': 'Active',
      'startWeight': 82.0,
      'weightHistory': [
        {'date': now.toIso8601String(), 'weight': 78.0},
      ],
      'transformationNote': 'Keep hydrating well',
    });

    final controller = AiDietController(
      dietService: _CapturingAiDietService((suggestion, preferredLanguage) {
        return {
          'targetSummary':
              'ദിവസം ഏകദേശം 1,900 കാലറിയും 110 ഗ്രാം പ്രോട്ടീനും ($preferredLanguage)',
          'breakfast': 'രണ്ട് മുട്ടയുടെ വെള്ളയും കുറച്ച് ഓട്സ് കഞ്ഞിയും ($suggestion)',
          'lunch': 'ഒരു കപ്പ് ചോറും ചിക്കൻ കറിയും സാലഡും',
          'dinner': 'രണ്ട് ചപ്പാത്തിയും പനീർ ടിക്കയും',
          'generatedAt': DateTime.now().toIso8601String(),
        };
      }),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: MemberDetailScreen(
          memberId: 'M_LANG_1',
          dietController: controller,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Preferred Language (Optional)'), findsOneWidget);
    await tester.ensureVisible(find.text('Share Diet on WhatsApp'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(
        TextField,
        'e.g. Malayalam, English, Manglish, Tamil...',
      ),
      'Malayalam',
    );
    await tester.enterText(
      find.widgetWithText(
        TextField,
        'e.g. Indian food, Non-veg, Pure veg, Vegan...',
      ),
      'High protein',
    );
    await tester.ensureVisible(find.text('Share Diet on WhatsApp'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate AI Diet Plan'));
    await tester.pumpAndSettle();

    final savedMap = HiveService.membersBox.get('M_LANG_1') as Map;
    expect(savedMap['dietLanguage'], 'Malayalam');
    expect(savedMap['dietSuggestion'], 'High protein');
    expect(savedMap['startWeight'], 82.0);
    expect(savedMap['transformationNote'], 'Keep hydrating well');
    expect((savedMap['weightHistory'] as List).length, 1);

    expect(
      find.text(
        'രണ്ട് മുട്ടയുടെ വെള്ളയും കുറച്ച് ഓട്സ് കഞ്ഞിയും (High protein)',
      ),
      findsOneWidget,
    );

    final breakfastText = tester.widget<Text>(
      find.text(
        'രണ്ട് മുട്ടയുടെ വെള്ളയും കുറച്ച് ഓട്സ് കഞ്ഞിയും (High protein)',
      ),
    );
    expect(breakfastText.style?.height, 1.45);

    final waUri = controller.buildWhatsAppUri(
      phone: '+91 98765 43210',
      memberName: 'Nabeel K',
      weight: 78.0,
      fitnessGoal: 'Fat Loss',
      dietPlan: Map<String, dynamic>.from(savedMap['dietPlan'] as Map),
    );
    expect(waUri.host, 'wa.me');
    expect(waUri.path, '/919876543210');
    expect(
      waUri.queryParameters['text'],
      contains('രണ്ട് മുട്ടയുടെ വെള്ളയും കുറച്ച് ഓട്സ് കഞ്ഞിയും'),
    );

    // Reopen screen with persisted Hive state to confirm typed language pre-fills.
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        home: MemberDetailScreen(
          memberId: 'M_LANG_1',
          dietController: controller,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final languageField = tester.widget<TextField>(
      find.widgetWithText(
        TextField,
        'e.g. Malayalam, English, Manglish, Tamil...',
      ),
    );
    expect(languageField.controller?.text, 'Malayalam');
  });

  test('MemberController builds WhatsApp admission receipts cleanly and preserves raw Hive keys on edit',
      () async {
    await HiveService.saveGymSetup(
      gymName: 'IRON PULSE GYM',
      ownerName: 'Nabeel',
      monthlyRate: 1000,
      isLockEnabled: false,
    );

    final ctrl = MemberController();
    addTearDown(ctrl.dispose);

    // 1. Direct 10-digit Indian phone + Partial Payment receipt.
    final partialUri = ctrl.buildAdmissionWhatsAppUri(
      memberId: 'MEM_101',
      name: 'Arjun Menon',
      phone: '9820451129',
      planName: '3 Months Standard — ₹3000',
      joinDate: DateTime(2026, 12, 15),
      expiryDate: DateTime(2027, 3, 15),
      totalFee: 3000,
      paidAmount: 2000,
      pendingAmount: 1000,
      paymentMethod: 'UPI / GPay',
      isPersonalTraining: true,
      assignedTrainer: 'Vikram',
    );
    expect(partialUri.host, 'wa.me');
    expect(partialUri.path, '/919820451129');
    final partialText = partialUri.queryParameters['text']!;
    expect(partialText, contains('*IRON PULSE GYM — WELCOME & FEE RECEIPT*'));
    expect(partialText, contains('Hi *Arjun Menon*, welcome to Iron Pulse Gym!'));
    expect(partialText, contains('Member ID: MEM_101'));
    expect(partialText, contains('(Personal Training)'));
    expect(partialText, contains('Start Date: 15 Dec 2026'));
    expect(partialText, contains('Expiry Date: 15 Mar 2027'));
    expect(partialText, contains('Total Fee: ₹3,000'));
    expect(partialText, contains('Paid Amount: ₹2,000'));
    expect(partialText, contains('Pending Balance: ₹1,000'));
    expect(partialText, contains('Payment Mode: UPI / GPay'));
    expect(partialText, contains('*PARTIAL PAYMENT*'));
    expect(
      partialText,
      contains('Please clear the pending balance of ₹1,000 at the desk.'),
    );

    // 2. Leading zero 11-digit phone + Paid In Full receipt.
    final paidFullUri = ctrl.buildAdmissionWhatsAppUri(
      memberId: 'MEM_102',
      name: 'Kavya',
      phone: '09845022110',
      planName: '1 Month Standard — ₹1000',
      joinDate: DateTime(2026, 12, 15),
      expiryDate: DateTime(2027, 1, 15),
      totalFee: 1000,
      paidAmount: 1000,
      pendingAmount: 0,
      paymentMethod: 'Cash',
    );
    expect(paidFullUri.path, '/919845022110');
    expect(paidFullUri.queryParameters['text'], contains('*PAID IN FULL*'));

    // 3. Invalid/empty phone falls back to contact picker + Payment Pending receipt.
    final fallbackUri = ctrl.buildAdmissionWhatsAppUri(
      memberId: 'MEM_103',
      name: 'Deepak',
      phone: '123',
      planName: '2 Months Plan',
      joinDate: DateTime(2026, 12, 15),
      expiryDate: DateTime(2027, 2, 15),
      totalFee: 2000,
      paidAmount: 0,
      pendingAmount: 2000,
    );
    expect(fallbackUri.path, '/');
    expect(fallbackUri.queryParameters['text'], contains('*PAYMENT PENDING*'));
    expect(fallbackUri.queryParameters['text'], contains('₹2,000'));

    // 4. addMember populates & consumes pendingWhatsAppUri, whereas updateMember merges raw keys & stays null.
    ctrl.nameController.text = 'Meera Nair';
    ctrl.phoneController.text = '+91 98765 43210';
    ctrl.selectPlanByLabel('1 Month Standard — ₹1000');
    ctrl.selectPaymentMode('UPI / GPay');
    ctrl.amountPaidController.text = '1000';

    final addErr = await ctrl.addMember();
    expect(addErr, isNull);
    final pendingUri = ctrl.consumePendingWhatsAppUri();
    expect(pendingUri, isNotNull);
    expect(pendingUri!.path, '/919876543210');
    expect(ctrl.consumePendingWhatsAppUri(), isNull);

    final addedEntry = HiveService.membersBox.values.first as Map;
    final addedId = addedEntry['id'].toString();
    final withExtras = Map<String, dynamic>.from(addedEntry)
      ..['dietPlan'] = {'breakfast': 'Oats'}
      ..['dietSuggestion'] = 'Pure veg'
      ..['dietLanguage'] = 'Malayalam'
      ..['weightHistory'] = [
        {'weight': 64.0, 'date': '2026-12-15'},
      ]
      ..['beforePhotoPath'] = '/tmp/before.jpg'
      ..['afterPhotoPath'] = '/tmp/after.jpg'
      ..['transformationNote'] = 'Week 1 start';
    await HiveService.membersBox.put(addedId, withExtras);

    final editCtrl = MemberController(memberId: addedId);
    addTearDown(editCtrl.dispose);
    editCtrl.nameController.text = 'Meera Updated';
    final updateErr = await editCtrl.updateMember();
    expect(updateErr, isNull);
    expect(editCtrl.pendingWhatsAppUri, isNull);

    final rawAfterUpdate = HiveService.membersBox.get(addedId) as Map;
    expect(rawAfterUpdate['name'], 'Meera Updated');
    expect(rawAfterUpdate['dietPlan'], {'breakfast': 'Oats'});
    expect(rawAfterUpdate['dietSuggestion'], 'Pure veg');
    expect(rawAfterUpdate['dietLanguage'], 'Malayalam');
    expect((rawAfterUpdate['weightHistory'] as List).length, 1);
    expect(rawAfterUpdate['beforePhotoPath'], '/tmp/before.jpg');
    expect(rawAfterUpdate['afterPhotoPath'], '/tmp/after.jpg');
    expect(rawAfterUpdate['transformationNote'], 'Week 1 start');
  });

  testWidgets('New member Save pops safely back to Dashboard without lifecycle errors',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await HiveService.saveGymSetup(
      gymName: 'IRON PULSE GYM',
      ownerName: 'Nabeel',
      monthlyRate: 1000,
      isLockEnabled: false,
    );

    final launched = <Uri>[];
    WhatsappService.launcherOverride = (uri) async {
      launched.add(uri);
      return true;
    };
    addTearDown(() => WhatsappService.launcherOverride = null);

    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.dashboard));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Member'));
    await tester.pumpAndSettle();
    expect(find.text('Add Gym Member'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter member name'),
      'Rahul V',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter phone number'),
      '9895011223',
    );

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Select membership plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 Month Standard — ₹1000').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Cash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Member'));
    await tester.pumpAndSettle();

    expect(find.text('IRON PULSE GYM'), findsOneWidget);
    expect(HiveService.membersBox.length, 1);
    final saved = HiveService.membersBox.values.first as Map;
    expect(saved['name'], 'Rahul V');
    expect(launched.length, 1);
    expect(launched.first.path, '/919895011223');
    expect(
      launched.first.queryParameters['text'],
      contains('*IRON PULSE GYM — WELCOME & FEE RECEIPT*'),
    );
  });

  test('WhatsappService normalizes phones and builds all 5 receipt and reminder URIs consistently',
      () {
    expect(WhatsappService.normalizeIndianPhone('9820451129'), '919820451129');
    expect(
      WhatsappService.normalizeIndianPhone('09820451129'),
      '919820451129',
    );
    expect(
      WhatsappService.normalizeIndianPhone('+91 98204 51129'),
      '919820451129',
    );
    expect(WhatsappService.normalizeIndianPhone('12345'), '');

    final pickerUri = WhatsappService.buildChatOrPickerUri(
      phone: '',
      message: 'Hello Iron Pulse',
    );
    expect(pickerUri.path, '/');
    expect(pickerUri.queryParameters['text'], 'Hello Iron Pulse');

    final pendingUri = WhatsappService.buildPendingFeeReminderUri(
      name: 'Kiran Das',
      phone: '9895011223',
      totalFee: 3000,
      paidAmount: 1500,
      pendingBalance: 1500,
      expiryDate: DateTime(2026, 12, 20),
    );
    expect(pendingUri.path, '/919895011223');
    expect(pendingUri.queryParameters['text'], contains('PAYMENT REMINDER'));
    expect(
      pendingUri.queryParameters['text'],
      contains('Pending Balance: ₹1,500'),
    );

    final expiringUri = WhatsappService.buildExpiringSoonReminderUri(
      name: 'Nabeel',
      phone: '9876543210',
      daysLeft: 2,
      expiryDate: DateTime(2026, 12, 17),
      pendingBalance: 500,
      planName: '3 Months Standard',
    );
    expect(
      expiringUri.queryParameters['text'],
      contains('expires in 2 days'),
    );
    expect(expiringUri.queryParameters['text'], contains('Pending Balance: ₹500'));

    final expiredUri = WhatsappService.buildExpiredReminderUri(
      name: 'Deepak',
      phone: '9876500000',
      expiryDate: DateTime(2026, 12, 10),
      overdueDays: 5,
      pendingBalance: 2000,
      planName: 'Monthly Plan',
    );
    expect(expiredUri.queryParameters['text'], contains('expired 5 days ago'));
    expect(
      expiredUri.queryParameters['text'],
      contains('MEMBERSHIP EXPIRY REMINDER'),
    );
  });

  testWidgets('DashboardScreen and MemberDetailScreen trigger WhatsappService reminder cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    await HiveService.membersBox.put('M_REM_EXP', {
      'id': 'M_REM_EXP',
      'name': 'Rohan Expired',
      'phone': '9820451129',
      'planMonths': 1,
      'planName': '1 Month Standard',
      'totalFee': 1000.0,
      'amountPaid': 500.0,
      'balanceDue': 500.0,
      'joinDate': now.subtract(const Duration(days: 34)).toIso8601String(),
      'expiryDate': now.subtract(const Duration(days: 4)).toIso8601String(),
      'status': 'Active',
    });

    final dashCtrl = DashboardController();
    addTearDown(dashCtrl.dispose);
    final alertItem = dashCtrl.data.expiredMembers.first;
    final alertUri = dashCtrl.buildAlertWhatsAppUri(alertItem);
    expect(alertUri.path, '/919820451129');
    expect(
      alertUri.queryParameters['text'],
      contains('MEMBERSHIP EXPIRY REMINDER'),
    );

    final detailCtrl = MemberDetailController('M_REM_EXP');
    addTearDown(detailCtrl.dispose);
    final detailUri = detailCtrl.buildReminderWhatsAppUri();
    expect(detailUri, isNotNull);
    expect(detailUri!.path, '/919820451129');

    final launchedUris = <Uri>[];
    bool nextLaunchResult = false;
    WhatsappService.launcherOverride = (uri) async {
      launchedUris.add(uri);
      return nextLaunchResult;
    };
    addTearDown(() => WhatsappService.launcherOverride = null);

    await tester.pumpWidget(
      const MaterialApp(home: MemberDetailScreen(memberId: 'M_REM_EXP')),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chat_bubble_outline), findsAtLeastNWidgets(2));
    await tester.tap(find.byIcon(Icons.chat_bubble_outline).first);
    await tester.pumpAndSettle();
    expect(launchedUris.length, 1);
    expect(launchedUris.last.path, '/919820451129');
    expect(find.text('Could not open WhatsApp'), findsOneWidget);

    nextLaunchResult = true;
    await tester.pumpWidget(
      MyApp(key: UniqueKey(), initialRoute: AppRoutes.dashboard),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Rohan Expired'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chat_bubble_outline).first);
    await tester.pumpAndSettle();
    expect(launchedUris.length, 2);
    expect(launchedUris.last.path, '/919820451129');
    expect(
      launchedUris.last.queryParameters['text'],
      contains('MEMBERSHIP EXPIRY REMINDER'),
    );

    nextLaunchResult = false;
    await tester.tap(find.byIcon(Icons.chat_bubble_outline).first);
    await tester.pumpAndSettle();
    expect(find.text('Could not open WhatsApp'), findsOneWidget);
  });

  testWidgets(
      'Dashboard opens ExpiredMembersScreen with WhatsApp reminder, raw-safe Soft Delete/Undo, and RemovedMembersScreen Permanent Delete',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    await HiveService.membersBox.put('M_EXP_1', {
      'id': 'M_EXP_1',
      'name': 'Arjun Expired',
      'phone': '9876543210',
      'planMonths': 3,
      'planName': '3 Months Pro',
      'totalFee': 3000.0,
      'amountPaid': 2000.0,
      'balanceDue': 1000.0,
      'joinDate': now.subtract(const Duration(days: 100)).toIso8601String(),
      'expiryDate': now.subtract(const Duration(days: 12)).toIso8601String(),
      'status': 'Active',
      'dietPlan': {'breakfast': 'Oats & eggs'},
      'dietSuggestion': 'Indian high protein',
      'dietLanguage': 'Malayalam',
      'weightHistory': [
        {'weight': 80.0, 'date': '2026-10-01'},
      ],
      'beforePhotoPath': '/tmp/before.png',
      'afterPhotoPath': '/tmp/after.png',
      'transformationNote': 'Keep pushing',
    });

    await HiveService.membersBox.put('M_ACT_OK', {
      'id': 'M_ACT_OK',
      'name': 'Active Member',
      'phone': '9800000001',
      'planMonths': 1,
      'planName': '1 Month',
      'totalFee': 1000.0,
      'amountPaid': 1000.0,
      'balanceDue': 0.0,
      'joinDate': now.toIso8601String(),
      'expiryDate': now.add(const Duration(days: 15)).toIso8601String(),
      'status': 'Active',
    });

    final launched = <Uri>[];
    WhatsappService.launcherOverride = (uri) async {
      launched.add(uri);
      return true;
    };
    addTearDown(() => WhatsappService.launcherOverride = null);

    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.dashboard));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Expired Members'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expired Members'));
    await tester.pumpAndSettle();

    expect(find.text('1 EXPIRED'), findsOneWidget);
    expect(find.text('Arjun Expired'), findsOneWidget);
    expect(find.text('Active Member'), findsNothing);
    expect(find.text('Expired 12 days ago'), findsOneWidget);
    expect(find.text('Due ₹1,000'), findsOneWidget);

    await tester.tap(find.text('WhatsApp Reminder'));
    await tester.pumpAndSettle();
    expect(launched.length, 1);
    expect(launched.first.path, '/919876543210');
    expect(
      launched.first.queryParameters['text'],
      contains('*IRON PULSE GYM — MEMBERSHIP EXPIRY REMINDER*'),
    );

    // Soft Delete -> status 'removed' & removedAt set + raw keys preserved -> Undo restores 'expired'.
    await tester.tap(find.text('Soft Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No expired members'), findsOneWidget);
    final softDeleted = HiveService.membersBox.get('M_EXP_1') as Map;
    expect(softDeleted['status'], 'removed');
    expect(softDeleted['removedAt'], isNotNull);
    expect(softDeleted['dietLanguage'], 'Malayalam');
    expect(softDeleted['transformationNote'], 'Keep pushing');

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Arjun Expired'), findsOneWidget);
    final undone = HiveService.membersBox.get('M_EXP_1') as Map;
    expect(undone['status'], 'expired');
    expect(undone.containsKey('removedAt'), isFalse);

    // Soft delete again -> open RemovedMembersScreen -> Permanent Delete removes record from Hive.
    await tester.tap(find.text('Soft Delete'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      MyApp(key: UniqueKey(), initialRoute: AppRoutes.removedMembers),
    );
    await tester.pumpAndSettle();
    expect(find.text('Arjun Expired'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);
    expect(find.text('Permanent Delete'), findsOneWidget);

    await tester.tap(find.text('Permanent Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(HiveService.membersBox.containsKey('M_EXP_1'), isFalse);
    expect(find.text('No removed members'), findsOneWidget);
  });

  testWidgets(
      'TrainersDirectoryView and shared AppCard render zero-data defaults, filters, cards, and callbacks cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // 1. Default empty state verification.
    await tester.pumpWidget(
      const MaterialApp(home: TrainersDirectoryView()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Trainers Directory'), findsOneWidget);
    expect(find.text('0 PT • 0 Normal (0 Coaches)'), findsOneWidget);
    expect(find.text('PT Trainers (0)'), findsOneWidget);
    expect(find.text('Normal (0)'), findsOneWidget);
    expect(
      find.widgetWithText(TextField, 'Search trainers by name or phone...'),
      findsOneWidget,
    );
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Salary Paid'), findsOneWidget);
    expect(find.text('Salary Pending'), findsOneWidget);
    expect(find.text('Morning Shift'), findsOneWidget);
    expect(find.text('Evening Shift'), findsOneWidget);
    expect(find.text('No trainers added yet'), findsOneWidget);
    expect(find.byIcon(Icons.person_add_alt_1), findsOneWidget);

    // 2. Populated TrainerCard list, overflow safety under large font scale, and callbacks.
    int? tappedTab;
    int? tappedFilter;
    String? searchQuery;
    bool addTapped = false;
    bool trashTapped = false;
    bool cardTapped = false;
    bool editTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: TrainersDirectoryView(
            ptCount: 1,
            normalCount: 1,
            removedCount: 2,
            selectedTabIndex: 1,
            selectedFilterIndex: 2,
            onTabChanged: (index) => tappedTab = index,
            onFilterChanged: (index) => tappedFilter = index,
            onSearchChanged: (value) => searchQuery = value,
            onAddTap: () => addTapped = true,
            onTrashTap: () => trashTapped = true,
            trainers: [
              const AppCard(
                borderRadius: 16,
                title: '',
                subtitle: 'PT • 0 Clients • \u20B90',
                statusLabel: 'Paid',
                statusColor: AppColors.successGreen,
                showEditButton: true,
              ),
              AppCard(
                borderRadius: 16,
                title: 'Very Long Coach Name For Overflow Safety Check',
                subtitle: 'PT • 4 Clients • \u20B925,000',
                detailText: '+91 98765 43210',
                statusLabel: 'Pending',
                statusColor: AppColors.primaryOrange,
                showEditButton: true,
                onTap: () => cardTapped = true,
                onEditTap: () => editTapped = true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 PT • 1 Normal (2 Coaches)'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('PT • 0 Clients • ₹0'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('PT • 4 Clients • ₹25,000'), findsOneWidget);

    await tester.tap(find.text('PT Trainers (1)'));
    await tester.tap(find.text('Salary Paid'));
    await tester.tap(find.byIcon(Icons.person_add_alt_1));
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.tap(find.byIcon(Icons.edit_outlined).last);
    await tester.tap(find.text('+91 98765 43210'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Search trainers by name or phone...'),
      'Coach',
    );
    await tester.pumpAndSettle();

    expect(tappedTab, 0);
    expect(tappedFilter, 1);
    expect(addTapped, isTrue);
    expect(trashTapped, isTrue);
    expect(editTapped, isTrue);
    expect(cardTapped, isTrue);
    expect(searchQuery, 'Coach');
    expect(tester.takeException(), isNull);
  });

  test('TrainerModel serialization handles defaults, copyWith, and legacy fields', () {
    const model = TrainerModel(
      id: 'TR_101',
      name: 'Rajesh Nair',
      phone: '+91 98470 11223',
    );
    expect(model.trainerType, 'PT');
    expect(model.salaryAmount, 0.0);
    expect(model.isSalaryPaid, isFalse);
    expect(model.shift, 'Morning');
    expect(model.isDeleted, isFalse);
    expect(model.deletedAt, isNull);

    final deletedNow = DateTime(2026, 12, 16, 10, 30);
    final updated = model.copyWith(
      trainerType: 'Normal',
      salaryAmount: 18500,
      isSalaryPaid: true,
      shift: 'Evening',
      photoPath: '/tmp/coach.jpg',
      isDeleted: true,
      deletedAt: deletedNow,
    );
    final map = updated.toMap();
    expect(map['trainerType'], 'Normal');
    expect(map['isPersonalTrainer'], isFalse);
    expect(map['status'], 'Removed');
    expect(map['shiftTiming'], '02:00 PM - 10:00 PM');

    final restored = updated.copyWith(
      isDeleted: false,
      clearPhotoPath: true,
      clearDeletedAt: true,
    );
    expect(restored.photoPath, isNull);
    expect(restored.deletedAt, isNull);

    final legacyParsed = TrainerModel.fromMap({
      'id': 'TR_OLD',
      'name': 'Deepak',
      'phone': '9999988888',
      'isPersonalTrainer': false,
      'shiftTiming': '04:00 PM - 10:00 PM',
      'status': 'Removed',
    });
    expect(legacyParsed.trainerType, 'Normal');
    expect(legacyParsed.shift, 'Evening');
    expect(legacyParsed.isDeleted, isTrue);
  });

  test('TrainerController computes dynamic counts, PT clientCount, CRUD, and filtering reactively', () async {
    final controller = TrainerController();
    addTearDown(controller.dispose);

    // Seed raw extra key to confirm raw map merge preservation.
    await HiveService.trainersBox.put('TR_PT1', {
      'id': 'TR_PT1',
      'name': 'Arjun V',
      'phone': '+91 98000 11111',
      'trainerType': 'PT',
      'salaryAmount': 25000.0,
      'isSalaryPaid': true,
      'shift': 'Morning',
      'customExtra': 'keep_me',
    });
    await controller.saveTrainer(
      const TrainerModel(
        id: 'TR_PT2',
        name: 'Vikram S',
        phone: '+91 98000 22222',
        trainerType: 'PT',
        salaryAmount: 20000,
        isSalaryPaid: false,
        shift: 'Evening',
      ),
    );
    await controller.saveTrainer(
      const TrainerModel(
        id: 'TR_N1',
        name: 'Manoj K',
        phone: '+91 98000 33333',
        trainerType: 'Normal',
        salaryAmount: 15000,
        isSalaryPaid: false,
        shift: 'Morning',
      ),
    );

    // Active PT members matched by trainerId OR assignedTrainer name (excluding Removed/Normal).
    await HiveService.membersBox.put('M1', {
      'id': 'M1',
      'name': 'Client 1',
      'isPersonalTraining': true,
      'trainerId': 'TR_PT1',
      'assignedTrainer': 'Arjun V',
      'status': 'Active',
    });
    await HiveService.membersBox.put('M2', {
      'id': 'M2',
      'name': 'Client 2',
      'isPersonalTraining': true,
      'assignedTrainer': 'arjun v',
      'status': 'Active',
    });
    await HiveService.membersBox.put('M3', {
      'id': 'M3',
      'name': 'Removed Client',
      'isPersonalTraining': true,
      'trainerId': 'TR_PT1',
      'status': 'Removed',
    });
    await HiveService.membersBox.put('M4', {
      'id': 'M4',
      'name': 'Normal Client',
      'isPersonalTraining': false,
      'assignedTrainer': 'Manoj K',
      'status': 'Active',
    });
    await Future<void>.delayed(Duration.zero);

    expect(controller.ptCount, 2);
    expect(controller.normalCount, 1);
    expect(controller.deletedCount, 0);

    final pt1 = controller.filteredTrainers.firstWhere((t) => t.id == 'TR_PT1');
    final pt2 = controller.filteredTrainers.firstWhere((t) => t.id == 'TR_PT2');
    expect(controller.clientCountFor(pt1), 2);
    expect(controller.clientCountFor(pt2), 0);

    // Toggle salary preserves custom raw key and updates reactive list.
    await controller.toggleSalaryPaid('TR_PT2');
    await Future<void>.delayed(Duration.zero);
    expect(
      controller.filteredTrainers.firstWhere((t) => t.id == 'TR_PT2').isSalaryPaid,
      isTrue,
    );
    final rawPt1 = HiveService.trainersBox.get('TR_PT1') as Map;
    expect(rawPt1['customExtra'], 'keep_me');

    // Search + Filter chips + Tabs.
    controller.setSearchQuery('9800022222');
    expect(controller.filteredTrainers.map((t) => t.id), ['TR_PT2']);
    controller.setSearchQuery('');
    controller.setFilter('Evening Shift');
    expect(controller.filteredTrainers.map((t) => t.id), ['TR_PT2']);
    controller.setFilter('All');
    controller.setTab(1);
    expect(controller.filteredTrainers.map((t) => t.id), ['TR_N1']);
    expect(controller.clientCountFor(controller.filteredTrainers.first), 0);

    // Soft-delete -> Restore -> Permanent Delete.
    await controller.softDeleteTrainer('TR_N1');
    await Future<void>.delayed(Duration.zero);
    expect(controller.normalCount, 0);
    expect(controller.deletedCount, 1);
    expect(controller.deletedTrainers.single.id, 'TR_N1');

    await controller.restoreTrainer('TR_N1');
    await Future<void>.delayed(Duration.zero);
    expect(controller.normalCount, 1);
    expect(controller.deletedCount, 0);

    await controller.permanentlyDeleteTrainer('TR_N1');
    await Future<void>.delayed(Duration.zero);
    expect(HiveService.trainersBox.containsKey('TR_N1'), isFalse);
  });

  testWidgets(
      'TrainersDirectoryScreen binds live Hive trainers, soft-deletes with Undo, restores/deletes in Trash, and opens from Dashboard',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    // Seed 1 PT trainer, 1 Normal trainer, and 2 active PT clients for PT trainer.
    final controller = TrainerController();
    await controller.saveTrainer(
      const TrainerModel(
        id: 'TR_A',
        name: 'Coach Arjun',
        phone: '+91 98111 00001',
        trainerType: 'PT',
        salaryAmount: 25000,
        isSalaryPaid: true,
        shift: 'Morning',
      ),
    );
    await controller.saveTrainer(
      const TrainerModel(
        id: 'TR_B',
        name: 'Coach Bala',
        phone: '+91 98222 00002',
        trainerType: 'Normal',
        salaryAmount: 14000,
        isSalaryPaid: false,
        shift: 'Evening',
      ),
    );
    await HiveService.membersBox.put('MEM_A1', {
      'id': 'MEM_A1',
      'name': 'Client Alpha',
      'isPersonalTraining': true,
      'trainerId': 'TR_A',
      'status': 'Active',
    });
    await HiveService.membersBox.put('MEM_A2', {
      'id': 'MEM_A2',
      'name': 'Client Beta',
      'isPersonalTraining': true,
      'assignedTrainer': 'Coach Arjun',
      'status': 'Active',
    });
    controller.dispose();

    await tester.pumpWidget(
      MaterialApp(
        routes: AppRoutes.routes,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        home: const TrainersDirectoryScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 PT • 1 Normal (2 Coaches)'), findsOneWidget);
    expect(find.text('Coach Arjun'), findsOneWidget);
    expect(find.text('PT • 2 Clients • ₹25,000'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);

    // Filter chip excluding Coach Arjun shows contextual empty state.
    await tester.ensureVisible(find.text('Salary Pending'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salary Pending'));
    await tester.pumpAndSettle();
    expect(find.text('No matching trainers'), findsOneWidget);

    await tester.ensureVisible(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    // Long press -> ConfirmDialog -> Soft delete + Undo SnackBar.
    await tester.longPress(find.text('Coach Arjun'));
    await tester.pumpAndSettle();
    expect(find.text('Move to Trash?'), findsOneWidget);
    await tester.tap(find.text('Move to Trash'));
    await tester.pumpAndSettle();

    expect(find.text('0 PT • 1 Normal (1 Coaches)'), findsOneWidget);
    expect(find.text('No trainers added yet'), findsOneWidget);
    expect(find.text('Coach Arjun moved to Trash'), findsOneWidget);

    // Dismiss SnackBar and open Trash modal to Restore Coach Arjun.
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold))).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Trash Archive'), findsOneWidget);
    expect(find.text('Coach Arjun'), findsOneWidget);

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    expect(find.text('Trash is empty'), findsOneWidget);

    // Close bottom sheet and verify Coach Arjun is back in active list.
    Navigator.of(tester.element(find.text('Trash Archive'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('1 PT • 1 Normal (2 Coaches)'), findsOneWidget);

    // Move Coach Arjun back to Trash and test permanent delete from Trash UI.
    await tester.longPress(find.text('Coach Arjun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Move to Trash'));
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold))).hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_forever_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Delete Permanently?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Trash is empty'), findsOneWidget);
    expect(HiveService.trainersBox.containsKey('TR_A'), isFalse);

    Navigator.of(tester.element(find.text('Trash Archive'))).pop();
    await tester.pumpAndSettle();

    // Dashboard Trainers navigation opens TrainersDirectoryScreen.
    await HiveService.settingsBox.put('gym_name', 'IronPulse Gym');
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.dashboard));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trainers'));
    await tester.pumpAndSettle();
    expect(find.text('Trainers Directory'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
      'TrainerController addTrainer, updateTrainer, validation, unique IDs, and shift inference work cleanly',
      () async {
    expect(TrainerModel.inferShiftFromTiming('06:00 AM - 02:00 PM'), 'Morning');
    expect(TrainerModel.inferShiftFromTiming('02:00 PM - 10:00 PM'), 'Evening');
    expect(TrainerModel.inferShiftFromTiming('04:30 PM - 09:30 PM'), 'Evening');
    expect(TrainerModel.inferShiftFromTiming('Evening Shift'), 'Evening');

    final controller = TrainerController();
    addTearDown(controller.dispose);

    expect(
      controller.validateTrainerForm(name: '', phone: ''),
      'Please enter trainer name',
    );
    expect(
      controller.validateTrainerForm(name: 'Coach Kiran', phone: ''),
      'Please enter phone number',
    );
    expect(
      controller.validateTrainerForm(
        name: 'Coach Kiran',
        phone: '+91 98765 11122',
        salaryText: '-10',
      ),
      'Enter a valid salary amount',
    );

    final firstResult = await controller.addTrainer(
      name: 'Coach Kiran',
      phone: '+91 98765 11122',
      isPersonalTrainer: false,
      shiftTiming: '04:00 PM - 10:00 PM',
      photoPath: '/tmp/kiran.jpg',
    );
    expect(firstResult.isSuccess, isTrue);
    expect(controller.normalCount, 1);
    expect(controller.ptCount, 0);
    expect(controller.totalCount, 1);

    // Second back-to-back add generates distinct TR_ ID without collision.
    final secondResult = await controller.addTrainer(
      name: 'Coach Vivek',
      phone: '+91 98765 33344',
      isPersonalTrainer: true,
      shiftTiming: '06:00 AM - 02:00 PM',
      salaryAmount: 22000,
      isSalaryPaid: true,
      photoPath: '/tmp/vivek.jpg',
    );
    expect(secondResult.isSuccess, isTrue);
    final vivek = secondResult.trainer!;
    expect(vivek.id.startsWith('TR_'), isTrue);
    expect(controller.ptCount, 1);
    expect(controller.normalCount, 1);
    expect(controller.totalCount, 2);
    expect(HiveService.trainersBox.length, 2);

    // Attach custom extra key to confirm raw-map preservation & zero duplicates during Edit mode.
    final rawVivek =
        Map<String, dynamic>.from(HiveService.trainersBox.get(vivek.id) as Map);
    rawVivek['extraNote'] = 'senior_coach';
    await HiveService.trainersBox.put(vivek.id, rawVivek);

    final updateResult = await controller.submitTrainerForm(
      existingTrainer: vivek,
      name: 'Coach Vivek Nair',
      phone: '+91 98765 33344',
      isPersonalTrainer: true,
      shiftTiming: '02:00 PM - 10:00 PM',
      salaryText: '25000',
      photoPath: vivek.photoPath,
    );
    expect(updateResult.isSuccess, isTrue);
    expect(HiveService.trainersBox.length, 2);

    final updatedMap = HiveService.trainersBox.get(vivek.id) as Map;
    expect(updatedMap['name'], 'Coach Vivek Nair');
    expect(updatedMap['shift'], 'Evening');
    expect(updatedMap['shiftTiming'], '02:00 PM - 10:00 PM');
    expect(updatedMap['salaryAmount'], 25000.0);
    expect(updatedMap['isSalaryPaid'], isTrue);
    expect(updatedMap['photoPath'], '/tmp/vivek.jpg');
    expect(updatedMap['extraNote'], 'senior_coach');
  });

  testWidgets(
      'TrainersDirectoryScreen navigates to TrainersAddEditScreen for Add and Edit modes with pre-fill and zero Hive duplicates',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    expect(const TrainersAddEditScreen().isEditMode, isFalse);
    expect(
      const TrainersAddEditScreen(
        existingTrainer: TrainerModel(
          id: 'TR_CHECK',
          name: 'Check',
          phone: '999',
        ),
      ).isEditMode,
      isTrue,
    );

    await tester.pumpWidget(
      MaterialApp(
        routes: AppRoutes.routes,
        onGenerateRoute: AppRoutes.onGenerateRoute,
        home: const TrainersDirectoryScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 PT • 0 Normal (0 Coaches)'), findsOneWidget);

    // Open Add Trainer via header + button.
    await tester.tap(find.byIcon(Icons.person_add_alt_1));
    await tester.pumpAndSettle();
    expect(find.byType(TrainersAddEditScreen), findsOneWidget);
    expect(find.text('Add Trainer'), findsOneWidget);
    expect(find.text('Save Trainer'), findsOneWidget);

    // Empty save shows validation error and stays on Add Trainer screen.
    await tester.tap(find.text('Save Trainer'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter trainer name'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Coach Meera',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      '+91 98950 12345',
    );
    await tester.tap(find.text('Normal Trainer'));
    await tester.enterText(
      find.byType(TextFormField).at(2),
      '02:00 PM - 10:00 PM',
    );
    await tester.enterText(
      find.byType(TextFormField).at(3),
      '18000',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Trainer'));
    await tester.pumpAndSettle();

    // Directory updates reactively after popping back.
    expect(HiveService.trainersBox.length, 1);
    expect(find.text('Trainers Directory'), findsOneWidget);
    expect(find.text('0 PT • 1 Normal (1 Coaches)'), findsOneWidget);
    expect(find.text('Normal (1)'), findsOneWidget);

    // Preserve extra raw metadata (e.g. createdAt / paid flag / existing photo) before Edit Mode test.
    final createdKey = HiveService.trainersBox.keys.first.toString();
    final createdRaw =
        Map<String, dynamic>.from(HiveService.trainersBox.get(createdKey) as Map);
    createdRaw['isSalaryPaid'] = true;
    createdRaw['photoPath'] = '/tmp/meera_old.jpg';
    createdRaw['createdAt'] = '2026-12-01T08:00:00.000';
    await HiveService.trainersBox.put(createdKey, createdRaw);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Normal (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Coach Meera'), findsOneWidget);
    expect(find.text('Normal • 0 Clients • ₹18,000'), findsOneWidget);

    // Tap Edit icon on card to open pre-filled Edit Trainer mode.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Edit Trainer'), findsOneWidget);
    expect(find.text('Update Trainer'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Coach Meera'), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, '+91 98950 12345'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(TextFormField, '02:00 PM - 10:00 PM'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextFormField, '18000'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Coach Meera Menon',
    );
    await tester.tap(find.text('Personal Trainer'));
    await tester.enterText(
      find.byType(TextFormField).at(2),
      '06:00 AM - 02:00 PM',
    );
    await tester.enterText(
      find.byType(TextFormField).at(3),
      '22000',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Update Trainer'));
    await tester.pumpAndSettle();
    expect(find.text('Update Trainer?'), findsOneWidget);
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    // Verify in-place Hive update created zero duplicates and preserved photo/paid/createdAt metadata.
    expect(HiveService.trainersBox.length, 1);
    final updatedMeera = HiveService.trainersBox.get(createdKey) as Map;
    expect(updatedMeera['name'], 'Coach Meera Menon');
    expect(updatedMeera['salaryAmount'], 22000.0);
    expect(updatedMeera['isSalaryPaid'], isTrue);
    expect(updatedMeera['photoPath'], '/tmp/meera_old.jpg');
    expect(updatedMeera['createdAt'], '2026-12-01T08:00:00.000');

    expect(find.text('1 PT • 0 Normal (1 Coaches)'), findsOneWidget);
    await tester.tap(find.text('PT Trainers (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Coach Meera Menon'), findsOneWidget);
    expect(find.text('PT • 0 Clients • ₹22,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _DelayedAiDietService extends AiDietService {
  final Future<Map<String, dynamic>> _future;

  _DelayedAiDietService(this._future);

  @override
  Future<Map<String, dynamic>> generateDietPlan({
    required String memberName,
    required double weight,
    required double height,
    double? bmi,
    String? fitnessGoal,
    String? allergies,
    required bool isPersonalTraining,
    String suggestion = '',
    String preferredLanguage = '',
  }) {
    return _future;
  }
}

class _ThrowingAiDietService extends AiDietService {
  final Object _error;

  _ThrowingAiDietService(this._error);

  @override
  Future<Map<String, dynamic>> generateDietPlan({
    required String memberName,
    required double weight,
    required double height,
    double? bmi,
    String? fitnessGoal,
    String? allergies,
    required bool isPersonalTraining,
    String suggestion = '',
    String preferredLanguage = '',
  }) async {
    if (_error is SocketException || _error is TimeoutException) {
      throw Exception('No internet');
    }
    throw _error;
  }
}

class _CapturingAiDietService extends AiDietService {
  final Map<String, dynamic> Function(
    String suggestion,
    String preferredLanguage,
  ) _builder;

  _CapturingAiDietService(this._builder);

  @override
  Future<Map<String, dynamic>> generateDietPlan({
    required String memberName,
    required double weight,
    required double height,
    double? bmi,
    String? fitnessGoal,
    String? allergies,
    required bool isPersonalTraining,
    String suggestion = '',
    String preferredLanguage = '',
  }) async {
    return _builder(suggestion, preferredLanguage);
  }
}
