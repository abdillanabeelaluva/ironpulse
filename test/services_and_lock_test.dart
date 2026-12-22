import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/services/backup_service.dart';
import 'package:ironpulse/core/services/contact_launcher_service.dart';
import 'package:ironpulse/core/services/salary_payment/controllers/salary_payment_controller.dart';
import 'package:ironpulse/core/services/salary_payment/models/salary_payment_model.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/features/auth/controllers/auth_controller.dart';
import 'package:ironpulse/features/auth/views/lock_screen.dart';
import 'package:ironpulse/features/members/controllers/member_controller.dart';
import 'package:ironpulse/features/settings/controllers/settings_controller.dart';
import 'package:ironpulse/features/settings/views/settings_screen.dart';
import 'package:ironpulse/features/trainers/controllers/trainer_controller.dart';
import 'package:ironpulse/features/trainers/models/trainer_model.dart';
import 'package:ironpulse/features/trainers/views/trainer_detail_screen.dart';

void main() {
  late Directory tempHiveDir;
  late Box<dynamic> settingsBox;
  late Box<dynamic> membersBox;
  late Box<dynamic> paymentsBox;
  late Box<dynamic> trainersBox;
  late Box<dynamic> trainerPaymentsBox;
  late Box<dynamic> attendanceBox;
  late Box<dynamic> expensesBox;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempHiveDir = Directory.systemTemp.createTempSync('ironpulse_services_test_');
    Hive.init(tempHiveDir.path);
    settingsBox = await Hive.openBox<dynamic>(HiveService.settingsBoxName);
    membersBox = await Hive.openBox<dynamic>(HiveService.membersBoxName);
    paymentsBox = await Hive.openBox<dynamic>(HiveService.paymentsBoxName);
    trainersBox = await Hive.openBox<dynamic>(HiveService.trainersBoxName);
    trainerPaymentsBox =
        await Hive.openBox<dynamic>(HiveService.trainerPaymentsBoxName);
    attendanceBox = await Hive.openBox<dynamic>(HiveService.attendanceBoxName);
    expensesBox = await Hive.openBox<dynamic>(HiveService.expensesBoxName);
  });

  setUp(() async {
    ContactLauncherService.launcherOverride = null;
    await Future.wait([
      settingsBox.clear(),
      membersBox.clear(),
      paymentsBox.clear(),
      trainersBox.clear(),
      trainerPaymentsBox.clear(),
      attendanceBox.clear(),
      expensesBox.clear(),
    ]);
  });

  tearDownAll(() async {
    ContactLauncherService.launcherOverride = null;
    await Hive.close();
    if (tempHiveDir.existsSync()) {
      tempHiveDir.deleteSync(recursive: true);
    }
  });

  group('ContactLauncherService', () {
    test('buildPhoneCallUri builds valid tel URIs and rejects invalid/blank numbers', () {
      expect(
        ContactLauncherService.buildPhoneCallUri('9876543210')?.toString(),
        'tel:9876543210',
      );
      expect(
        ContactLauncherService.buildPhoneCallUri('+91 98765 43210')?.toString(),
        'tel:+919876543210',
      );
      expect(ContactLauncherService.buildPhoneCallUri(''), isNull);
      expect(ContactLauncherService.buildPhoneCallUri('   '), isNull);
      expect(ContactLauncherService.buildPhoneCallUri('12345'), isNull);
      expect(ContactLauncherService.buildPhoneCallUri('abc'), isNull);
    });

    test('openDialer delegates formatted tel URI cleanly', () async {
      Uri? launched;
      ContactLauncherService.launcherOverride = (uri) async {
        launched = uri;
        return true;
      };

      expect(await ContactLauncherService.openDialer('98765 43210'), isTrue);
      expect(launched?.scheme, 'tel');
      expect(launched?.path, '9876543210');

      expect(await ContactLauncherService.openDialer('123'), isFalse);
    });
  });

  group('BackupService offline JSON & 12-month CSV', () {
    test('exports Hive boxes to JSON, rejects invalid JSON, and restores cleanly', () async {
      await settingsBox.put('gym_name', 'IRON PULSE KOCHI');
      await membersBox.put('M_1', {
        'id': 'M_1',
        'name': 'Arjun',
        'joinDate': DateTime(2026, 12, 1),
      });
      await trainersBox.put('TR_1', {
        'id': 'TR_1',
        'name': 'Kavya',
      });

      final service = BackupService(
        boxOverrides: <String, Box<dynamic>>{
          HiveService.settingsBoxName: settingsBox,
          HiveService.membersBoxName: membersBox,
          HiveService.paymentsBoxName: paymentsBox,
          HiveService.trainersBoxName: trainersBox,
          HiveService.trainerPaymentsBoxName: trainerPaymentsBox,
          HiveService.attendanceBoxName: attendanceBox,
          HiveService.expensesBoxName: expensesBox,
        },
      );

      final exportedJson = service.buildBackupJson(
        exportedAt: DateTime(2026, 12, 18, 10, 0),
      );

      // Invalid/corrupted payloads must be rejected cleanly.
      expect(service.validateAndParseBackupJson(''), isNull);
      expect(service.validateAndParseBackupJson('{invalid json'), isNull);
      expect(
        service.validateAndParseBackupJson('{"app":"OtherApp","version":1,"boxes":{}}'),
        isNull,
      );
      expect(
        service.validateAndParseBackupJson('{"app":"IronPulse","version":1,"boxes":"bad"}'),
        isNull,
      );

      final parsed = service.validateAndParseBackupJson(exportedJson);
      expect(parsed, isNotNull);
      expect(parsed!['app'], 'IronPulse');
      expect(parsed['version'], 1);
      final boxes = parsed['boxes'] as Map<String, dynamic>;
      expect(boxes.containsKey(HiveService.settingsBoxName), isTrue);
      expect(boxes.containsKey(HiveService.membersBoxName), isTrue);
      // Empty optional boxes omitted.
      expect(boxes.containsKey(HiveService.attendanceBoxName), isFalse);

      // Mutate local state, then restore backup and verify restoration.
      await settingsBox.put('gym_name', 'CHANGED');
      await membersBox.clear();

      final restore = await service.restoreBackup(parsed);
      expect(restore.isSuccess, isTrue);
      expect(settingsBox.get('gym_name'), 'IRON PULSE KOCHI');
      expect((membersBox.get('M_1') as Map)['name'], 'Arjun');
    });

    test('buildTwelveMonthReportCsv computes real Hive collections, salaries paid, and clean zeros when empty',
        () async {
      final service = BackupService(
        boxOverrides: <String, Box<dynamic>>{
          HiveService.settingsBoxName: settingsBox,
          HiveService.membersBoxName: membersBox,
          HiveService.paymentsBoxName: paymentsBox,
          HiveService.trainersBoxName: trainersBox,
          HiveService.trainerPaymentsBoxName: trainerPaymentsBox,
          HiveService.attendanceBoxName: attendanceBox,
          HiveService.expensesBoxName: expensesBox,
        },
      );

      final emptyCsv = service.buildTwelveMonthReportCsv(
        referenceDate: DateTime(2026, 12, 18),
      );
      final emptyLines = emptyCsv.split('\n');
      expect(emptyLines.length, 13);
      expect(
        emptyLines.first,
        'Month,Member Collections (INR),Trainer Salaries Paid (INR),Net (INR),Paid Member Count,Paid Trainer Count',
      );
      expect(emptyLines.last, 'Dec 2026,0,0,0,0,0');

      await paymentsBox.put('P_1', {
        'memberId': 'M_1',
        'amount': 3000,
        'date': DateTime(2026, 12, 5).toIso8601String(),
      });
      await paymentsBox.put('P_2', {
        'memberId': 'M_2',
        'amount': 1500,
        'date': DateTime(2026, 12, 10).toIso8601String(),
      });
      await trainerPaymentsBox.put('TR_1_2026_12', {
        'trainerId': 'TR_1',
        'amount': 2000,
        'monthKey': '2026_12',
        'status': 'paid',
        'paidAt': DateTime(2026, 12, 12).toIso8601String(),
      });
      // Pending trainer payout must NOT be counted as paid.
      await trainerPaymentsBox.put('TR_2_2026_12', {
        'trainerId': 'TR_2',
        'amount': 5000,
        'monthKey': '2026_12',
        'status': 'pending',
      });

      final populatedCsv = service.buildTwelveMonthReportCsv(
        referenceDate: DateTime(2026, 12, 18),
      );
      final lines = populatedCsv.split('\n');
      expect(lines.length, 13);
      expect(lines.last, 'Dec 2026,4500,2000,2500,2,1');
    });
  });

  group('LockScreen & Settings Backup UI', () {
    testWidgets('LockScreen unlocks via AuthController and reaches Dashboard', (tester) async {
      await tester.runAsync(() async {
        await settingsBox.put('gym_name', 'IRON PULSE GYM');
      });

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

      final authController = AuthController();
      addTearDown(authController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          routes: <String, WidgetBuilder>{
            AppRoutes.dashboard: (_) => const Scaffold(
                  body: Center(child: Text('DASHBOARD_HOME')),
                ),
          },
          home: LockScreen(controller: authController),
        ),
      );
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      expect(find.text('IronPulse is Locked'), findsOneWidget);
      expect(find.text('Unlock'), findsOneWidget);

      await tester.tap(find.byKey(const Key('lock_unlock_btn')));
      await tester.pumpAndSettle();

      expect(find.text('DASHBOARD_HOME'), findsOneWidget);
    });

    testWidgets('SettingsScreen wires Backup & 12-Month Export options cleanly', (tester) async {
      String? lastSavedMime;
      String? lastSavedName;
      final backupService = BackupService(
        isAndroidChecker: () => true,
        boxOverrides: <String, Box<dynamic>>{
          HiveService.settingsBoxName: settingsBox,
          HiveService.membersBoxName: membersBox,
          HiveService.paymentsBoxName: paymentsBox,
          HiveService.trainersBoxName: trainersBox,
          HiveService.trainerPaymentsBoxName: trainerPaymentsBox,
        },
        invoker: (method, args) async {
          if (method == 'saveTextFile') {
            lastSavedName = args['fileName']?.toString();
            lastSavedMime = args['mimeType']?.toString();
            return <String, dynamic>{
              'status': 'saved',
              'message': 'File exported successfully.',
            };
          }
          return <String, dynamic>{'status': 'cancelled'};
        },
      );
      final settingsController = SettingsController(backupService: backupService);
      addTearDown(settingsController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: SettingsScreen(controller: settingsController),
        ),
      );
      await tester.pumpAndSettle();

      // Open bottom export choice sheet and select 12-Month Financial Report (CSV).
      await tester.tap(
        find.text('Export 12-Month Report & Offline Backup (.zip / PDF)'),
      );
      await tester.pumpAndSettle();

      expect(find.text('12-Month Financial Report (CSV)'), findsOneWidget);
      await tester.tap(find.text('12-Month Financial Report (CSV)'));
      await tester.pumpAndSettle();

      expect(lastSavedMime, 'text/csv');
      expect(lastSavedName, startsWith('ironpulse_12m_report_'));
      expect(lastSavedName, endsWith('.csv'));
    });
  });

  group('Reactivity & Dispose Bug Fixes', () {
    test('MemberController.dispose disposes FocusNodes, bodyMetricsTick, and listeners cleanly', () {
      final controller = MemberController();
      controller.weightController.text = '70';
      controller.heightController.text = '175';
      expect(controller.bodyMetricsTick.value, 2);

      controller.dispose();

      expect(
        () => controller.bodyMetricsTick.addListener(() {}),
        throwsFlutterError,
      );
      expect(
        () => controller.weightFocusNode.addListener(() {}),
        throwsFlutterError,
      );
      expect(
        () => controller.heightFocusNode.addListener(() {}),
        throwsFlutterError,
      );
      expect(
        () => controller.weightController.addListener(() {}),
        throwsFlutterError,
      );
    });

    test('SettingsController auto-reloads full SettingsModel on external settings_box writes',
        () async {
      final controller = SettingsController();
      addTearDown(controller.dispose);
      int notifications = 0;
      controller.addListener(() => notifications++);

      expect(controller.settings.gymName, 'IRON PULSE GYM');
      expect(controller.settings.monthlyBaseRate, 1000.0);

      await settingsBox.putAll(<String, dynamic>{
        'gym_name': 'TITAN GYM KOCHI',
        'default_monthly_rate': 1800.0,
        're_admission_rule': false,
        'is_lock_enabled': false,
        'season_theme_mode': 'onam',
      });
      await Future<void>.delayed(Duration.zero);

      expect(notifications, greaterThan(0));
      expect(controller.settings.gymName, 'TITAN GYM KOCHI');
      expect(controller.settings.monthlyBaseRate, 1800.0);
      expect(controller.settings.reAdmissionRule, isFalse);
      expect(controller.settings.isLockEnabled, isFalse);
      expect(controller.activeSeason, SeasonTheme.onam);
      AppTheme.applySeasonMode(SeasonThemeMode.normal);
    });

    test('SalaryPaymentController auto-refreshes cached record on external trainer_payments_box changes',
        () async {
      final controller = SalaryPaymentController(
        paymentsBox: trainerPaymentsBox,
        settingsBox: settingsBox,
      );
      addTearDown(controller.dispose);

      const monthKey = '2026_12';
      final initial = await controller.loadOrCreateForMonth(
        trainerId: 'tr_live',
        trainerName: 'Arjun',
        defaultAmount: 18000,
        monthKey: monthKey,
      );
      expect(initial.isPaid, isFalse);

      int notifications = 0;
      controller.addListener(() => notifications++);

      // Simulate external write / backup restore directly into trainer_payments_box.
      await trainerPaymentsBox.put(
        'tr_live_2026_12',
        initial
            .copyWith(
              amount: 21000,
              status: PaymentStatus.paid,
              paymentMode: 'upi',
              paidAt: DateTime(2026, 12, 18),
            )
            .toMap(),
      );
      await Future<void>.delayed(Duration.zero);

      expect(notifications, greaterThan(0));
      expect(controller.currentRecord?.isPaid, isTrue);
      expect(controller.currentRecord?.amount, 21000);
      expect(controller.currentRecord?.paymentMode, 'upi');

      // Clearing box reverts record back to Pending cleanly.
      await trainerPaymentsBox.clear();
      await Future<void>.delayed(Duration.zero);
      expect(controller.currentRecord?.isPaid, isFalse);
      expect(controller.currentRecord?.amount, 18000);
    });

    testWidgets(
      'TrainerDetailScreen auto-refreshes trainer/payment on external Hive edits and handles deletion',
      (tester) async {
        final trainer = TrainerModel(
          id: 'tr_live_1',
          name: 'Kavya Nair',
          phone: '9876543210',
          salaryAmount: 20000,
          upiId: 'kavya@okaxis',
        );
        final monthKey = SalaryPaymentController.currentMonthKey();
        await tester.runAsync(() async {
          await trainersBox.put(trainer.id, trainer.toMap());
        });

        final trainerController = TrainerController();
        final paymentController = SalaryPaymentController(
          paymentsBox: trainerPaymentsBox,
          settingsBox: settingsBox,
        );
        addTearDown(() {
          trainerController.dispose();
          paymentController.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: TrainerDetailScreen(
              trainerId: trainer.id,
              trainerController: trainerController,
              paymentController: paymentController,
            ),
          ),
        );
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();

        expect(find.text('Kavya Nair'), findsOneWidget);
        expect(find.text('UPI ID: kavya@okaxis'), findsOneWidget);
        expect(find.text('PENDING'), findsOneWidget);

        // External write to trainers_box + trainer_payments_box (e.g., Backup Restore).
        await tester.runAsync(() async {
          await trainersBox.put(
            trainer.id,
            trainer.copyWith(name: 'Kavya Menon', upiId: 'kavya.m@ybl').toMap(),
          );
          await trainerPaymentsBox.put('${trainer.id}_$monthKey', {
            'id': '${trainer.id}_$monthKey',
            'trainerId': trainer.id,
            'trainerName': 'Kavya Menon',
            'amount': 20000.0,
            'monthKey': monthKey,
            'note': 'Monthly Salary',
            'status': 'paid',
            'paymentMode': 'upi',
            'paidAt': DateTime.now().toIso8601String(),
            'updatedAt': DateTime.now().toIso8601String(),
          });
        });
        await tester.pump();

        expect(find.text('Kavya Menon'), findsOneWidget);
        expect(find.text('UPI ID: kavya.m@ybl'), findsOneWidget);
        expect(find.text('PAID'), findsOneWidget);

        // Deleting trainer externally transitions gracefully to missing state.
        await tester.runAsync(() async {
          await trainersBox.delete(trainer.id);
        });
        await tester.pump();

        expect(find.text('Trainer not found'), findsOneWidget);
      },
    );
  });
}
