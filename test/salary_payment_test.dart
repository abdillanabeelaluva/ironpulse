import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/services/salary_payment/controllers/salary_payment_controller.dart';
import 'package:ironpulse/core/services/salary_payment/controllers/upi_intent_service.dart';
import 'package:ironpulse/core/services/salary_payment/models/salary_payment_model.dart';
import 'package:ironpulse/core/services/salary_payment/views/salary_payment_screen.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/features/trainers/controllers/trainer_controller.dart';
import 'package:ironpulse/features/trainers/models/trainer_model.dart';
import 'package:ironpulse/features/trainers/views/trainer_detail_screen.dart';
import 'package:ironpulse/features/trainers/views/trainers_add_edit_screen.dart';

void main() {
  late Directory tempHiveDir;
  late Box<dynamic> settingsBox;
  late Box<dynamic> trainersBox;
  late Box<dynamic> membersBox;
  late Box<dynamic> paymentsBox;
  late Box<dynamic> trainerPaymentsBox;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempHiveDir = Directory.systemTemp.createTempSync('ironpulse_salary_test_');
    Hive.init(tempHiveDir.path);
    settingsBox = await Hive.openBox<dynamic>(HiveService.settingsBoxName);
    membersBox = await Hive.openBox<dynamic>(HiveService.membersBoxName);
    paymentsBox = await Hive.openBox<dynamic>(HiveService.paymentsBoxName);
    trainersBox = await Hive.openBox<dynamic>(HiveService.trainersBoxName);
    trainerPaymentsBox =
        await Hive.openBox<dynamic>(HiveService.trainerPaymentsBoxName);
  });

  setUp(() async {
    await Future.wait([
      settingsBox.clear(),
      membersBox.clear(),
      paymentsBox.clear(),
      trainersBox.clear(),
      trainerPaymentsBox.clear(),
    ]);
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempHiveDir.existsSync()) {
      tempHiveDir.deleteSync(recursive: true);
    }
  });

  TrainerModel sampleTrainer({
    String id = 'tr_101',
    String name = 'Kavya Nair',
    String phone = '9876543210',
    String trainerType = 'PT',
    double salaryAmount = 22000,
    String? upiId = 'kavya@okaxis',
  }) {
    return TrainerModel(
      id: id,
      name: name,
      phone: phone,
      trainerType: trainerType,
      salaryAmount: salaryAmount,
      upiId: upiId,
    );
  }

  group('SalaryPaymentModel & TrainerModel', () {
    test('serializes SalaryPaymentModel and preserves nullable/backward keys', () {
      final paidTime = DateTime(2026, 12, 17, 10, 30);
      final updatedTime = DateTime(2026, 12, 17, 10, 31);
      final model = SalaryPaymentModel(
        id: 'tr_101_2026_12',
        trainerId: 'tr_101',
        trainerName: 'Kavya Nair',
        amount: 22000,
        monthKey: '2026_12',
        note: 'Dec Salary + Bonus',
        status: PaymentStatus.paid,
        paymentMode: 'upi',
        utrRef: 'UTR123456',
        paidAt: paidTime,
        lastUpiResponse: 'Status=SUCCESS',
        upiIdSnapshot: 'kavya@okaxis',
        updatedAt: updatedTime,
      );

      final roundtrip = SalaryPaymentModel.fromMap(model.toMap());
      expect(roundtrip.id, model.id);
      expect(roundtrip.trainerId, 'tr_101');
      expect(roundtrip.amount, 22000);
      expect(roundtrip.monthKey, '2026_12');
      expect(roundtrip.status, PaymentStatus.paid);
      expect(roundtrip.isPaid, true);
      expect(roundtrip.paymentMode, 'upi');
      expect(roundtrip.utrRef, 'UTR123456');
      expect(roundtrip.paidAt, paidTime);
      expect(roundtrip.upiIdSnapshot, 'kavya@okaxis');

      final pendingCopy = roundtrip.copyWith(
        status: PaymentStatus.pending,
        clearPaidAt: true,
        clearUtrRef: true,
        clearUpiIdSnapshot: true,
      );
      expect(pendingCopy.isPaid, false);
      expect(pendingCopy.paidAt, isNull);
      expect(pendingCopy.utrRef, isNull);
      expect(pendingCopy.upiIdSnapshot, isNull);
    });

    test('TrainerModel handles optional upiId safely for existing records', () {
      final legacy = TrainerModel.fromMap({
        'id': 'TR_OLD',
        'name': 'Rohan Das',
        'phone': '9000011111',
        'salaryAmount': 15000,
      });
      expect(legacy.upiId, isNull);

      final updated = legacy.copyWith(upiId: 'rohan@ybl');
      final roundtrip = TrainerModel.fromMap(updated.toMap());
      expect(roundtrip.upiId, 'rohan@ybl');
    });
  });

  group('SalaryPaymentController offline Hive & validation logic', () {
    test('validates positive amount, UPI ID format, and missing-UPI helper', () {
      final controller = SalaryPaymentController(
        paymentsBox: trainerPaymentsBox,
        settingsBox: settingsBox,
      );
      addTearDown(controller.dispose);

      expect(controller.validateAmount(''), isNotNull);
      expect(controller.validateAmount('0'), isNotNull);
      expect(controller.validateAmount('-50'), isNotNull);
      expect(controller.validateAmount('abc'), isNotNull);
      expect(controller.validateAmount('22000'), isNull);

      expect(controller.validateUpiId(null), isNotNull);
      expect(controller.validateUpiId(''), isNotNull);
      expect(controller.validateUpiId('invalidupi'), isNotNull);
      expect(controller.validateUpiId('@okaxis'), isNotNull);
      expect(controller.validateUpiId('coach@'), isNotNull);
      expect(controller.validateUpiId('kavya.nair@okaxis'), isNull);

      expect(controller.hasValidUpiId(null), false);
      expect(controller.hasValidUpiId(''), false);
      expect(controller.hasValidUpiId('bad-upi'), false);
      expect(controller.hasValidUpiId('kavya@okaxis'), true);

      expect(SalaryPaymentController.formatMonthLabel('2026_12'), 'December 2026');
    });

    test('loadOrCreateForMonth, manual markAsPaid, markAsPending, and updatePaymentRecord overwrite single Hive key',
        () async {
      final trainer = sampleTrainer();
      await trainersBox.put(trainer.id, trainer.toMap());

      final controller = SalaryPaymentController(
        paymentsBox: trainerPaymentsBox,
        settingsBox: settingsBox,
      );
      addTearDown(controller.dispose);

      const monthKey = '2026_12';
      final initial = await controller.loadOrCreateForMonth(
        trainerId: trainer.id,
        trainerName: trainer.name,
        defaultAmount: trainer.salaryAmount,
        monthKey: monthKey,
      );
      expect(initial.id, 'tr_101_2026_12');
      expect(initial.status, PaymentStatus.pending);
      expect(initial.paidAt, isNull);
      expect(initial.amount, 22000);

      // Manual markAsPaid
      final paid = await controller.markAsPaid(
        initial,
        amount: 22000,
        note: 'Dec Cash Salary',
        paymentMode: 'manual',
      );
      expect(paid.isPaid, true);
      expect(paid.paymentMode, 'manual');
      expect(paid.paidAt, isNotNull);
      expect(trainerPaymentsBox.length, 1);

      // In-place updatePaymentRecord
      final edited = await controller.updatePaymentRecord(
        paid.copyWith(
          amount: 23500,
          note: 'Updated bonus payout',
          paymentMode: 'upi',
          utrRef: 'UTR998877',
        ),
      );
      expect(trainerPaymentsBox.length, 1);
      expect(edited.amount, 23500);
      expect(edited.paymentMode, 'upi');
      expect(edited.utrRef, 'UTR998877');

      // markAsPending
      final reverted = await controller.markAsPending(edited);
      expect(trainerPaymentsBox.length, 1);
      expect(reverted.status, PaymentStatus.pending);
      expect(reverted.paidAt, isNull);
    });

    test('initiateDirectUpiPayment saves pending uip snapshot first and stays Pending on unknown/cancelled',
        () async {
      final trainer = sampleTrainer();
      final controllerUnknown = SalaryPaymentController(
        paymentsBox: trainerPaymentsBox,
        settingsBox: settingsBox,
        upiIntentService: UpiIntentService(
          isAndroidChecker: () => true,
          invoker: (_, _) async => <String, dynamic>{
            'status': 'cancelled',
            'rawResponse': '',
            'txnId': '',
            'approvalRefNo': '',
          },
        ),
      );
      addTearDown(controllerUnknown.dispose);

      final draft = await controllerUnknown.loadOrCreateForMonth(
        trainerId: trainer.id,
        trainerName: trainer.name,
        defaultAmount: trainer.salaryAmount,
        monthKey: '2026_12',
      );
      final cancelResult = await controllerUnknown.initiateDirectUpiPayment(
        record: draft,
        savedTrainerUpiId: trainer.upiId!,
        amount: 22000,
        note: 'Dec Salary',
      );
      expect(cancelResult.status, UpiLaunchStatus.cancelled);
      expect(controllerUnknown.currentRecord?.status, PaymentStatus.pending);
      expect(controllerUnknown.currentRecord?.paymentMode, 'upi');
      expect(controllerUnknown.currentRecord?.upiIdSnapshot, 'kavya@okaxis');

      final controllerSuccess = SalaryPaymentController(
        paymentsBox: trainerPaymentsBox,
        settingsBox: settingsBox,
        upiIntentService: UpiIntentService(
          isAndroidChecker: () => true,
          invoker: (_, _) async => <String, dynamic>{
            'status': 'success',
            'rawResponse': 'Status=SUCCESS&ApprovalRefNo=7123456789',
            'txnId': 'TXN55',
            'approvalRefNo': '7123456789',
          },
        ),
      );
      addTearDown(controllerSuccess.dispose);

      final successResult = await controllerSuccess.initiateDirectUpiPayment(
        record: controllerUnknown.currentRecord!,
        savedTrainerUpiId: trainer.upiId!,
        amount: 22000,
        note: 'Dec Salary',
      );
      expect(successResult.isSuccess, true);
      expect(controllerSuccess.currentRecord?.status, PaymentStatus.paid);
      expect(controllerSuccess.currentRecord?.utrRef, '7123456789');
    });

    test('UpiIntentService omits txnRef and sanitizes pn, tn, and am for P2P safety',
        () async {
      final capturedCalls = <Map<String, dynamic>>[];
      final service = UpiIntentService(
        isAndroidChecker: () => true,
        invoker: (method, args) async {
          expect(method, 'launchUpiPayment');
          capturedCalls.add(Map<String, dynamic>.from(args));
          return <String, dynamic>{'status': 'cancelled'};
        },
      );

      // Strips punctuation/non-ASCII and collapses spaces.
      await service.launchUpiPayment(
        upiId: '  kavya@okaxis ',
        payeeName: '  Kavya & Co.! (PT) — ₹  ',
        amount: 22000,
        note: '  Dec   Salary + Bonus!!  ',
      );
      expect(capturedCalls.length, 1);
      final first = capturedCalls.last;
      expect(first.containsKey('txnRef'), false);
      expect(first.containsKey('tr'), false);
      expect(first['upiId'], 'kavya@okaxis');
      expect(first['payeeName'], 'Kavya Co PT');
      expect(first['amount'], '22000.00');
      expect(first['note'], 'Dec Salary Bonus');

      // Falls back pn to "Trainer" and tn to "Monthly Salary" when sanitized values are empty.
      await service.launchUpiPayment(
        upiId: 'kavya@okaxis',
        payeeName: '@@@###',
        amount: 1500.5,
        note: '---!!!',
      );
      final second = capturedCalls.last;
      expect(second.containsKey('txnRef'), false);
      expect(second['payeeName'], 'Trainer');
      expect(second['amount'], '1500.50');
      expect(second['note'], 'Monthly Salary');
    });

    test('TrainerController validates optional UPI ID and persists on add/edit', () async {
      final trainerController = TrainerController();
      addTearDown(trainerController.dispose);

      expect(
        trainerController.validateTrainerForm(
          name: 'Kavya Nair',
          phone: '9876543210',
          upiId: '',
        ),
        isNull,
      );
      expect(
        trainerController.validateTrainerForm(
          name: 'Kavya Nair',
          phone: '9876543210',
          upiId: 'badformat',
        ),
        isNotNull,
      );

      final added = await trainerController.submitTrainerForm(
        name: 'Kavya Nair',
        phone: '9876543210',
        isPersonalTrainer: true,
        shiftTiming: '06:00 AM - 02:00 PM',
        salaryText: '22000',
        upiId: 'kavya@okaxis',
      );
      expect(added.isSuccess, true);
      expect(added.trainer?.upiId, 'kavya@okaxis');

      final updated = await trainerController.submitTrainerForm(
        existingTrainer: added.trainer,
        name: 'Kavya Nair',
        phone: '9876543210',
        isPersonalTrainer: true,
        shiftTiming: '06:00 AM - 02:00 PM',
        salaryText: '24000',
        upiId: 'kavya.new@ybl',
      );
      expect(updated.isSuccess, true);
      expect(updated.trainer?.upiId, 'kavya.new@ybl');
      expect(trainerController.findTrainerById(added.trainer!.id)?.upiId, 'kavya.new@ybl');
    });
  });

  group('UI flows (TrainerDetails, Add/Edit, SalaryPaymentScreen)', () {
    testWidgets(
      'SalaryPaymentScreen hides UPI ID and opens UPI ID Not Added dialog when trainer has no UPI',
      (tester) async {
        final trainerNoUpi = sampleTrainer(id: 'tr_noupi', salaryAmount: 19500, upiId: null);
        await tester.runAsync(() async {
          await trainersBox.put(trainerNoUpi.id, trainerNoUpi.toMap());
          await settingsBox.put('gym_name', 'IRON PULSE KERALA');
        });

        final controller = SalaryPaymentController(
          paymentsBox: trainerPaymentsBox,
          settingsBox: settingsBox,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            onGenerateRoute: AppRoutes.onGenerateRoute,
            home: SalaryPaymentScreen(
              trainer: trainerNoUpi,
              monthKey: '2026_12',
              controller: controller,
            ),
          ),
        );
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();

        expect(find.text('Pay Trainer Salary'), findsOneWidget);
        expect(find.text('IRON PULSE KERALA • December 2026 Payout'), findsOneWidget);
        expect(find.text('\u20B919,500 Base'), findsOneWidget);
        expect(find.text('Proceed to Pay \u20B919,500'), findsOneWidget);
        // Zero UPI ID fields or text displayed on Pay Mode UI.
        expect(find.text('Trainer UPI ID'), findsNothing);
        expect(find.text('Copy UPI ID'), findsNothing);
        expect(find.textContaining('@'), findsNothing);

        // Tap Proceed to Pay -> triggers missing UPI alert dialog offering Add UPI ID.
        await tester.tap(find.byKey(const Key('proceed_upi_pay_btn')));
        await tester.pumpAndSettle();
        expect(find.text('UPI ID Not Added'), findsOneWidget);
        expect(find.text('Add UPI ID'), findsOneWidget);

        await tester.tap(find.text('Add UPI ID'));
        await tester.pumpAndSettle();
        expect(find.byType(TrainersAddEditScreen), findsOneWidget);
        expect(find.byKey(const Key('trainer_upi_id_field')), findsOneWidget);
      },
    );

    testWidgets(
      'SalaryPaymentScreen shows Copy UPI ID & Copy Amount fallbacks when saved UPI exists and copies via Clipboard',
      (tester) async {
        final trainer = sampleTrainer(salaryAmount: 22000, upiId: 'kavya@okaxis');
        await tester.runAsync(() async {
          await trainersBox.put(trainer.id, trainer.toMap());
          await settingsBox.put('gym_name', 'IRON PULSE KERALA');
        });

        final clipboardLog = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            clipboardLog.add((args['text'] ?? '').toString());
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        final memPaymentsBox = await tester.runAsync(
          () => Hive.openBox<dynamic>(
            'test_mem_pay_fallback',
            bytes: Uint8List(0),
          ),
        );
        final controller = SalaryPaymentController(
          paymentsBox: memPaymentsBox,
          settingsBox: settingsBox,
          upiIntentService: UpiIntentService(
            isAndroidChecker: () => true,
            invoker: (_, _) async => <String, dynamic>{'status': 'cancelled'},
          ),
        );
        addTearDown(() async {
          controller.dispose();
          await memPaymentsBox?.close();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: SalaryPaymentScreen(
              trainer: trainer,
              monthKey: '2026_11',
              controller: controller,
            ),
          ),
        );
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();

        // Raw UPI ID still stays hidden inline on Pay Mode.
        expect(find.textContaining('@'), findsNothing);
        expect(find.byKey(const Key('copy_upi_id_btn')), findsOneWidget);
        expect(find.byKey(const Key('copy_amount_btn')), findsOneWidget);

        await tester.ensureVisible(find.byKey(const Key('copy_upi_id_btn')));
        await tester.tap(find.byKey(const Key('copy_upi_id_btn')));
        await tester.pumpAndSettle();
        expect(clipboardLog.last, 'kavya@okaxis');
        expect(find.text('UPI ID copied'), findsOneWidget);

        await tester.ensureVisible(find.byKey(const Key('copy_amount_btn')));
        await tester.tap(find.byKey(const Key('copy_amount_btn')));
        await tester.pumpAndSettle();
        expect(clipboardLog.last, '22000');
        expect(find.text('Amount copied (\u20B922,000)'), findsOneWidget);

        // Trigger UPI launch -> cancelled -> post-UPI fallback card also offers Copy actions.
        await tester.tap(find.byKey(const Key('proceed_upi_pay_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Confirm UPI Transfer'), findsOneWidget);
        await tester.tap(find.text('Keep Pending'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('fallback_copy_upi_id_btn')), findsOneWidget);
        expect(find.byKey(const Key('fallback_copy_amount_btn')), findsOneWidget);
        expect(find.byKey(const Key('register_manual_paid_btn')), findsOneWidget);
      },
    );

    testWidgets(
      'TrainerDetailScreen shows saved UPI ID in profile card and keeps Coach Info hidden',
      (tester) async {
        final trainer = sampleTrainer(upiId: 'kavya@okaxis');
        await tester.runAsync(() async {
          await trainersBox.put(trainer.id, trainer.toMap());
          await settingsBox.put('gym_name', 'IRON PULSE KERALA');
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
              initialTrainer: trainer,
              trainerController: trainerController,
              paymentController: paymentController,
            ),
          ),
        );
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();

        expect(find.text('Trainer Details'), findsOneWidget);
        expect(find.text('Kavya Nair'), findsOneWidget);
        expect(find.text('UPI ID: kavya@okaxis'), findsOneWidget);
        expect(find.text('Salary Payment'), findsOneWidget);
        expect(find.text('PENDING'), findsOneWidget);
        expect(find.text('Register as Paid'), findsOneWidget);
        expect(find.text('Pay Trainer Salary'), findsOneWidget);
        expect(find.text('Coach Information'), findsNothing);
        expect(find.text('Dec Attendance'), findsNothing);
        expect(find.text('Assigned PT Clients'), findsNothing);
      },
    );
  });
}
