import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/services/backup_service.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/features/attendance/controllers/member_attendance_controller.dart';
import 'package:ironpulse/features/attendance/controllers/trainer_attendance_controller.dart';
import 'package:ironpulse/features/attendance/models/attendance_model.dart';
import 'package:ironpulse/features/attendance/views/attendance_history_screen.dart';
import 'package:ironpulse/features/attendance/views/attendance_screen.dart';
import 'package:ironpulse/features/attendance/views/member_check_in_screen.dart';
import 'package:ironpulse/features/members/models/member_model.dart';
import 'package:ironpulse/features/members/views/members_directory_screen.dart';
import 'package:ironpulse/features/trainers/models/trainer_model.dart';

void main() {
  late Box<dynamic> settingsBox;
  late Box<dynamic> membersBox;
  late Box<dynamic> paymentsBox;
  late Box<dynamic> trainersBox;
  late Box<dynamic> trainerPaymentsBox;
  late Box<dynamic> attendanceBox;
  late Box<dynamic> expensesBox;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    settingsBox = await Hive.openBox<dynamic>(
      HiveService.settingsBoxName,
      bytes: Uint8List(0),
    );
    membersBox = await Hive.openBox<dynamic>(
      HiveService.membersBoxName,
      bytes: Uint8List(0),
    );
    paymentsBox = await Hive.openBox<dynamic>(
      HiveService.paymentsBoxName,
      bytes: Uint8List(0),
    );
    trainersBox = await Hive.openBox<dynamic>(
      HiveService.trainersBoxName,
      bytes: Uint8List(0),
    );
    trainerPaymentsBox = await Hive.openBox<dynamic>(
      HiveService.trainerPaymentsBoxName,
      bytes: Uint8List(0),
    );
    attendanceBox = await Hive.openBox<dynamic>(
      HiveService.attendanceBoxName,
      bytes: Uint8List(0),
    );
    expensesBox = await Hive.openBox<dynamic>(
      HiveService.expensesBoxName,
      bytes: Uint8List(0),
    );
  });

  setUp(() async {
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
    await Hive.close();
  });

  MemberModel makeMember({
    required String id,
    required String name,
    String phone = '9876543210',
    required DateTime joinDate,
    String status = 'Active',
  }) {
    return MemberModel(
      id: id,
      name: name,
      phone: phone,
      planMonths: 1,
      planName: 'Monthly',
      totalFee: 1000,
      amountPaid: 1000,
      balanceDue: 0,
      joinDate: joinDate,
      expiryDate: joinDate.add(const Duration(days: 30)),
      status: status,
    );
  }

  TrainerModel makeTrainer({
    required String id,
    required String name,
    String phone = '9000011111',
    bool isDeleted = false,
  }) {
    return TrainerModel(
      id: id,
      name: name,
      phone: phone,
      salaryAmount: 18000,
      isDeleted: isDeleted,
    );
  }

  group('AttendanceModel & BackupService compatibility', () {
    test('serializes JSON-safe ISO-8601 map and computes duration helpers', () {
      final checkIn = DateTime(2026, 12, 22, 6, 45);
      final checkOut = DateTime(2026, 12, 22, 8, 30);
      final dateKey = AttendanceModel.buildDateKey(checkIn);
      final id = AttendanceModel.buildRecordId(
        personType: 'member',
        personId: 'MEM_1',
        dateKey: dateKey,
      );

      final model = AttendanceModel(
        id: id,
        personId: 'MEM_1',
        personName: 'Arjun',
        personType: 'member',
        dateKey: dateKey,
        checkInTime: checkIn,
        checkOutTime: checkOut,
      );

      expect(model.id, 'member_MEM_1_2026-12-22');
      expect(model.isCheckedOut, true);
      expect(model.duration, const Duration(hours: 1, minutes: 45));

      final map = model.toMap();
      final decoded = jsonDecode(jsonEncode(map)) as Map<String, dynamic>;
      final roundtrip = AttendanceModel.fromMap(decoded);

      expect(roundtrip.id, model.id);
      expect(roundtrip.personId, 'MEM_1');
      expect(roundtrip.personName, 'Arjun');
      expect(roundtrip.personType, 'member');
      expect(roundtrip.dateKey, '2026-12-22');
      expect(roundtrip.checkInTime, checkIn);
      expect(roundtrip.checkOutTime, checkOut);
      expect(roundtrip.duration, const Duration(hours: 1, minutes: 45));

      final openRecord = roundtrip.copyWith(clearCheckOutTime: true);
      expect(openRecord.isCheckedOut, false);
      expect(openRecord.duration, isNull);
    });

    test('BackupService includes and validates attendance_box records cleanly',
        () async {
      final record = AttendanceModel(
        id: 'member_M1_2026-12-22',
        personId: 'M1',
        personName: 'Kiran',
        personType: 'member',
        dateKey: '2026-12-22',
        checkInTime: DateTime(2026, 12, 22, 7, 0),
      );
      await attendanceBox.put(record.id, record.toMap());

      final backup = BackupService(
        boxOverrides: {
          HiveService.settingsBoxName: settingsBox,
          HiveService.membersBoxName: membersBox,
          HiveService.paymentsBoxName: paymentsBox,
          HiveService.trainersBoxName: trainersBox,
          HiveService.trainerPaymentsBoxName: trainerPaymentsBox,
          HiveService.attendanceBoxName: attendanceBox,
          HiveService.expensesBoxName: expensesBox,
        },
      );

      final jsonText = backup.buildBackupJson();
      final parsed = backup.validateAndParseBackupJson(jsonText);
      expect(parsed, isNotNull);
      final boxes = parsed!['boxes'] as Map<String, dynamic>;
      expect(boxes.containsKey(HiveService.attendanceBoxName), true);
      final attMap = boxes[HiveService.attendanceBoxName] as Map<String, dynamic>;
      expect(attMap.containsKey(record.id), true);
    });
  });

  group('MemberAttendanceController', () {
    test('checks in/out member, notifies once per write, rejects removed & duplicates, persists cleanly',
        () async {
      var fakeNow = DateTime(2026, 12, 22, 6, 45);
      final activeMember = makeMember(
        id: 'M1',
        name: 'Kiran',
        joinDate: fakeNow.subtract(const Duration(days: 20)),
      );
      final removedMember = makeMember(
        id: 'M_DEL',
        name: 'Removed User',
        joinDate: fakeNow.subtract(const Duration(days: 30)),
        status: 'Removed',
      );
      await membersBox.put(activeMember.id, activeMember.toMap());
      await membersBox.put(removedMember.id, removedMember.toMap());

      final ctrl = MemberAttendanceController(
        attendanceBox: attendanceBox,
        membersBox: membersBox,
        clock: () => fakeNow,
      );
      int notifyCount = 0;
      ctrl.addListener(() => notifyCount++);

      expect(ctrl.memberPickerEntries.map((e) => e.id), ['M1']);
      expect(ctrl.daysLeftForMember(activeMember), 10);

      // Soft-deleted member rejected.
      final delRes = await ctrl.checkInMember(removedMember);
      expect(delRes.success, false);
      expect(notifyCount, 0);

      // Check-out before check-in rejected.
      final earlyOut = await ctrl.checkOutMember(activeMember.id);
      expect(earlyOut.success, false);
      expect(earlyOut.message, 'Not checked in today');

      // First check-in succeeds and fires exactly one notification even after Hive stream settles.
      final mRes = await ctrl.checkInMember(activeMember);
      expect(mRes.success, true);
      await Future<void>.delayed(Duration.zero);
      expect(notifyCount, 1);
      expect(ctrl.membersPresentCount, 1);
      expect(ctrl.memberCheckInsCount, 1);
      expect(ctrl.memberCheckOutsCount, 0);
      expect(ctrl.isMemberCheckedInToday('M1'), true);
      expect(ctrl.membersCurrentlyInGym.map((r) => r.personId), ['M1']);

      // Duplicate check-in while open rejected.
      fakeNow = DateTime(2026, 12, 22, 7, 15);
      final dupOpen = await ctrl.checkInMember(activeMember);
      expect(dupOpen.success, false);
      expect(dupOpen.message, 'Already checked in today');

      // Check-out updates duration & notifies once.
      fakeNow = DateTime(2026, 12, 22, 8, 30);
      final outRes = await ctrl.checkOutMember('M1');
      await Future<void>.delayed(Duration.zero);
      expect(outRes.success, true);
      expect(outRes.record!.duration, const Duration(hours: 1, minutes: 45));
      expect(notifyCount, 2);
      expect(ctrl.memberCheckOutsCount, 1);
      expect(ctrl.membersCurrentlyInGym, isEmpty);
      expect(ctrl.getTodayRecordForMember('M1')?.isCheckedOut, true);

      // Second check-out & duplicate check-in after check-out rejected.
      final dupOut = await ctrl.checkOutMember('M1');
      expect(dupOut.success, false);
      expect(dupOut.message, 'Already checked out today');
      final dupAfterOut = await ctrl.checkInMember(activeMember);
      expect(dupAfterOut.success, false);
      expect(dupAfterOut.message, 'Already checked in today');

      // Fresh controller reads persisted data from Hive.
      final fresh = MemberAttendanceController(
        attendanceBox: attendanceBox,
        membersBox: membersBox,
        clock: () => fakeNow,
      );
      addTearDown(fresh.dispose);
      expect(fresh.membersPresentCount, 1);
      expect(fresh.memberCheckOutsCount, 1);
      expect(
        AttendanceFormatters.averageDurationTextFromDurations(
          fresh.memberDurationsFor(fakeNow),
        ),
        '1h 45m',
      );

      // Dispose cleanly ignores subsequent box writes.
      ctrl.dispose();
      await attendanceBox.put(
        'member_M9_2026-12-22',
        AttendanceModel(
          id: 'member_M9_2026-12-22',
          personId: 'M9',
          personName: 'After Dispose',
          personType: 'member',
          dateKey: '2026-12-22',
          checkInTime: fakeNow,
        ).toMap(),
      );
      await Future<void>.delayed(Duration.zero);
      expect(notifyCount, 2);
    });

    test('membersCurrentlyInGym sorts latest first and ignores trainers, yesterday, and checked-out records',
        () async {
      final now = DateTime(2026, 12, 22, 10, 0);
      await attendanceBox.put(
        'member_M_YEST_2026-12-21',
        AttendanceModel(
          id: 'member_M_YEST_2026-12-21',
          personId: 'M_YEST',
          personName: 'Yesterday',
          personType: 'member',
          dateKey: '2026-12-21',
          checkInTime: DateTime(2026, 12, 21, 7, 0),
        ).toMap(),
      );
      await attendanceBox.put(
        'member_M_EARLY_2026-12-22',
        AttendanceModel(
          id: 'member_M_EARLY_2026-12-22',
          personId: 'M_EARLY',
          personName: 'Early',
          personType: 'member',
          dateKey: '2026-12-22',
          checkInTime: DateTime(2026, 12, 22, 6, 30),
        ).toMap(),
      );
      await attendanceBox.put(
        'member_M_LATE_2026-12-22',
        AttendanceModel(
          id: 'member_M_LATE_2026-12-22',
          personId: 'M_LATE',
          personName: 'Late',
          personType: 'member',
          dateKey: '2026-12-22',
          checkInTime: DateTime(2026, 12, 22, 8, 15),
        ).toMap(),
      );
      await attendanceBox.put(
        'member_M_OUT_2026-12-22',
        AttendanceModel(
          id: 'member_M_OUT_2026-12-22',
          personId: 'M_OUT',
          personName: 'Out',
          personType: 'member',
          dateKey: '2026-12-22',
          checkInTime: DateTime(2026, 12, 22, 6, 0),
          checkOutTime: DateTime(2026, 12, 22, 7, 30),
        ).toMap(),
      );
      await attendanceBox.put(
        'trainer_T1_2026-12-22',
        AttendanceModel(
          id: 'trainer_T1_2026-12-22',
          personId: 'T1',
          personName: 'Coach',
          personType: 'trainer',
          dateKey: '2026-12-22',
          checkInTime: DateTime(2026, 12, 22, 9, 0),
        ).toMap(),
      );

      final ctrl = MemberAttendanceController(
        attendanceBox: attendanceBox,
        membersBox: membersBox,
        clock: () => now,
      );
      addTearDown(ctrl.dispose);

      expect(
        ctrl.membersCurrentlyInGym.map((r) => r.personId).toList(),
        ['M_LATE', 'M_EARLY'],
      );
      expect(ctrl.membersPresentCount, 3);
      expect(ctrl.memberCheckInsCount, 3);
      expect(ctrl.memberCheckOutsCount, 1);

      ctrl.selectYesterday();
      expect(ctrl.dateFilterLabel, 'Yesterday');
      expect(ctrl.memberActivitiesFor(ctrl.selectedDate).map((e) => e.name), [
        'Yesterday',
      ]);
    });

    test('detects lowAttendanceMembers (>= 7 days joined, < 3 check-ins in 14 days, excluding removed & new)',
        () async {
      final today = DateTime(2026, 12, 22, 10, 0);
      final lowZero = makeMember(
        id: 'M_LOW0',
        name: 'Zero Visits',
        joinDate: today.subtract(const Duration(days: 14)),
      );
      final lowTwo = makeMember(
        id: 'M_LOW2',
        name: 'Two Visits',
        joinDate: today.subtract(const Duration(days: 30)),
      );
      final activeThree = makeMember(
        id: 'M_OK3',
        name: 'Three Visits',
        joinDate: today.subtract(const Duration(days: 30)),
      );
      final brandNew = makeMember(
        id: 'M_NEW',
        name: 'New Joiner',
        joinDate: today.subtract(const Duration(days: 3)),
      );
      final removed = makeMember(
        id: 'M_REM',
        name: 'Removed Member',
        joinDate: today.subtract(const Duration(days: 40)),
        status: 'Removed',
      );

      for (final m in [lowZero, lowTwo, activeThree, brandNew, removed]) {
        await membersBox.put(m.id, m.toMap());
      }

      // Old record outside 14-day window (excluded).
      await attendanceBox.put(
        'member_M_LOW0_2026-12-01',
        AttendanceModel(
          id: 'member_M_LOW0_2026-12-01',
          personId: 'M_LOW0',
          personName: 'Zero Visits',
          personType: 'member',
          dateKey: '2026-12-01',
          checkInTime: DateTime(2026, 12, 1, 7),
        ).toMap(),
      );

      for (final day in [15, 20]) {
        final key = '2026-12-$day';
        await attendanceBox.put(
          'member_M_LOW2_$key',
          AttendanceModel(
            id: 'member_M_LOW2_$key',
            personId: 'M_LOW2',
            personName: 'Two Visits',
            personType: 'member',
            dateKey: key,
            checkInTime: DateTime(2026, 12, day, 7),
          ).toMap(),
        );
      }

      for (final day in [10, 15, 22]) {
        final key = '2026-12-$day';
        await attendanceBox.put(
          'member_M_OK3_$key',
          AttendanceModel(
            id: 'member_M_OK3_$key',
            personId: 'M_OK3',
            personName: 'Three Visits',
            personType: 'member',
            dateKey: key,
            checkInTime: DateTime(2026, 12, day, 7),
          ).toMap(),
        );
      }

      final ctrl = MemberAttendanceController(
        attendanceBox: attendanceBox,
        membersBox: membersBox,
        clock: () => today,
      );
      addTearDown(ctrl.dispose);

      final low = ctrl.lowAttendanceMembers;
      expect(low.map((e) => e.member.id).toList(), ['M_LOW0', 'M_LOW2']);
      expect(low[0].recentCheckInsCount, 0);
      expect(low[1].recentCheckInsCount, 2);
    });
  });

  group('TrainerAttendanceController', () {
    test('checks in/out trainer, rejects deleted & duplicates, tracks trainersCurrentlyOnDuty & ignores member records',
        () async {
      var fakeNow = DateTime(2026, 12, 22, 6, 0);
      final coachA = makeTrainer(id: 'T1', name: 'Meera');
      final coachB = makeTrainer(id: 'T2', name: 'Rohan');
      final deletedCoach =
          makeTrainer(id: 'T_DEL', name: 'Old Coach', isDeleted: true);
      await trainersBox.put(coachA.id, coachA.toMap());
      await trainersBox.put(coachB.id, coachB.toMap());
      await trainersBox.put(deletedCoach.id, deletedCoach.toMap());

      // Seed a member check-in to confirm TrainerAttendanceController isolates trainer records.
      await attendanceBox.put(
        'member_M1_2026-12-22',
        AttendanceModel(
          id: 'member_M1_2026-12-22',
          personId: 'M1',
          personName: 'Member One',
          personType: 'member',
          dateKey: '2026-12-22',
          checkInTime: fakeNow,
        ).toMap(),
      );

      final ctrl = TrainerAttendanceController(
        attendanceBox: attendanceBox,
        trainersBox: trainersBox,
        clock: () => fakeNow,
      );
      int notifyCount = 0;
      ctrl.addListener(() => notifyCount++);

      expect(ctrl.trainerPickerEntries.map((e) => e.id).toList(), ['T1', 'T2']);
      expect(ctrl.trainersPresentCount, 0);

      final delRes = await ctrl.checkInTrainer(deletedCoach);
      expect(delRes.success, false);
      expect(notifyCount, 0);

      // Check-in coach A and later coach B.
      final resA = await ctrl.checkInTrainer(coachA);
      await Future<void>.delayed(Duration.zero);
      expect(resA.success, true);
      expect(notifyCount, 1);

      fakeNow = DateTime(2026, 12, 22, 6, 30);
      final resB = await ctrl.checkInTrainer(coachB);
      await Future<void>.delayed(Duration.zero);
      expect(resB.success, true);
      expect(notifyCount, 2);

      // Latest first.
      expect(
        ctrl.trainersCurrentlyOnDuty.map((r) => r.personId).toList(),
        ['T2', 'T1'],
      );
      expect(ctrl.isTrainerCheckedInToday('T1'), true);
      expect(ctrl.getTodayRecordForTrainer('T1')?.isCheckedOut, false);
      expect(ctrl.trainersPresentCount, 2);
      expect(ctrl.trainerCheckInsCount, 2);

      // Duplicate check-in rejected.
      final dup = await ctrl.checkInTrainer(coachA);
      expect(dup.success, false);
      expect(dup.message, 'Already checked in today');

      // Check-out coach A.
      fakeNow = DateTime(2026, 12, 22, 7, 30);
      final outA = await ctrl.checkOutTrainer('T1');
      await Future<void>.delayed(Duration.zero);
      expect(outA.success, true);
      expect(outA.record!.duration, const Duration(hours: 1, minutes: 30));
      expect(ctrl.trainerCheckOutsCount, 1);
      expect(ctrl.trainersCurrentlyOnDuty.map((r) => r.personId), ['T2']);

      // Re-check-out and re-check-in rejected.
      expect((await ctrl.checkOutTrainer('T1')).message,
          'Already checked out today');
      expect((await ctrl.checkInTrainer(coachA)).message,
          'Already checked in today');

      // Dispose cleanly removes listeners.
      ctrl.dispose();
      await attendanceBox.put(
        'trainer_T9_2026-12-22',
        AttendanceModel(
          id: 'trainer_T9_2026-12-22',
          personId: 'T9',
          personName: 'After Dispose',
          personType: 'trainer',
          dateKey: '2026-12-22',
          checkInTime: fakeNow,
        ).toMap(),
      );
      await Future<void>.delayed(Duration.zero);
      expect(notifyCount, 3);
    });
  });

  group('AttendanceScreen & AttendanceHistoryScreen UI wiring', () {
    testWidgets('Member & Trainer flows merge live activities cleanly with uniform theme and open AttendanceHistoryScreen',
        (tester) async {
      final now = DateTime.now();
      final member = makeMember(
        id: 'M_UI_1',
        name: 'Vikram Menon',
        joinDate: now.subtract(const Duration(days: 10)),
      );
      final removedMember = makeMember(
        id: 'M_UI_REM',
        name: 'Removed Roy',
        joinDate: now.subtract(const Duration(days: 20)),
        status: 'Removed',
      );
      final trainer = makeTrainer(id: 'T_UI_1', name: 'Ananya Rao');
      await membersBox.put(member.id, member.toMap());
      await membersBox.put(removedMember.id, removedMember.toMap());
      await trainersBox.put(trainer.id, trainer.toMap());

      final mCtrl = MemberAttendanceController(
        attendanceBox: attendanceBox,
        membersBox: membersBox,
      );
      final tCtrl = TrainerAttendanceController(
        attendanceBox: attendanceBox,
        trainersBox: trainersBox,
      );
      addTearDown(() {
        mCtrl.dispose();
        tCtrl.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          onGenerateRoute: AppRoutes.onGenerateRoute,
          routes: AppRoutes.routes,
          home: AttendanceScreen(
            memberController: mCtrl,
            trainerController: tCtrl,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No bottom navigation bar, empty defaults shown.
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(find.text('No recent activity yet'), findsOneWidget);
      expect(find.text('Attendance History'), findsOneWidget);

      // Step 1: AttendanceScreen -> MembersDirectoryScreen picker mode.
      await tester.tap(find.text('Member Check-in'));
      await tester.pumpAndSettle();
      expect(find.byType(MembersDirectoryScreen), findsOneWidget);
      expect(find.text('Select Member for Check-in'), findsOneWidget);
      expect(find.byIcon(Icons.person_add), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);

      // Switch to Normal tab and verify removed member is excluded.
      await tester.tap(find.text('Normal (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Removed Roy'), findsNothing);
      expect(find.text('Vikram Menon'), findsOneWidget);

      // Step 2: Select member -> MemberCheckInScreen opens.
      await tester.tap(find.text('Vikram Menon'));
      await tester.pumpAndSettle();
      expect(find.byType(MemberCheckInScreen), findsOneWidget);
      expect(find.text('Member Check-in'), findsOneWidget);
      expect(find.text('Mark member entry'), findsOneWidget);
      expect(find.text('ID verified'), findsOneWidget);
      expect(find.text('Membership active'), findsOneWidget);
      expect(find.text('Entry confirmed'), findsOneWidget);
      expect(find.text('Members in gym'), findsOneWidget);
      expect(find.text('No members currently in gym'), findsOneWidget);

      // Step 3: Confirm Check-in writes to Hive and pops back to AttendanceScreen.
      await tester.tap(find.byKey(const Key('confirm_member_checkin_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(MemberCheckInScreen), findsNothing);
      expect(find.text('In gym'), findsOneWidget);
      expect(find.text('Vikram Menon'), findsOneWidget);
      expect(mCtrl.membersPresentCount, 1);

      // Duplicate check-in from MemberCheckInScreen shows rejection without popping.
      await tester.tap(find.text('Member Check-in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Normal (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vikram Menon'));
      await tester.pumpAndSettle();
      expect(find.text('Already checked in today'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_member_checkin_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(MemberCheckInScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text('Already checked in today'),
        ),
        findsOneWidget,
      );

      // Dismiss SnackBar and Cancel back to AttendanceScreen.
      ScaffoldMessenger.of(tester.element(find.byType(MemberCheckInScreen)))
          .hideCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(MemberCheckInScreen), findsNothing);

      // Trainer Check-in via bottom sheet updates combined counts & recent activity.
      await tester.tap(find.text('Trainer Check-in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ananya Rao'));
      await tester.pumpAndSettle();
      expect(tCtrl.trainersPresentCount, 1);
      expect(find.text('On duty'), findsOneWidget);
      expect(find.text('Ananya Rao'), findsOneWidget);

      // Role filter cycles All staff -> Members -> Trainers -> All staff.
      await tester.tap(find.text('All staff'));
      await tester.pumpAndSettle();
      expect(find.text('Members'), findsOneWidget);
      expect(find.text('Vikram Menon'), findsOneWidget);
      expect(find.text('Ananya Rao'), findsNothing);
      await tester.tap(find.text('Members'));
      await tester.pumpAndSettle();
      expect(find.text('Trainers'), findsOneWidget);
      expect(find.text('Ananya Rao'), findsOneWidget);
      expect(find.text('Vikram Menon'), findsNothing);
      await tester.tap(find.text('Trainers'));
      await tester.pumpAndSettle();
      expect(find.text('All staff'), findsOneWidget);

      // Member Check-out sheet flow.
      await tester.tap(find.text('Member Check-out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vikram Menon').last);
      await tester.pumpAndSettle();
      expect(mCtrl.memberCheckOutsCount, 1);
      expect(mCtrl.membersCurrentlyInGym, isEmpty);
      expect(find.text('Out'), findsOneWidget);

      // Open Attendance History screen showing both records cleanly.
      await tester.ensureVisible(find.text('Attendance History'));
      await tester.tap(find.text('Attendance History'));
      await tester.pumpAndSettle();
      expect(find.byType(AttendanceHistoryScreen), findsOneWidget);
      expect(find.text('Vikram Menon'), findsOneWidget);
      expect(find.text('Ananya Rao'), findsOneWidget);
      expect(find.text('Duration'), findsWidgets);
    });
  });
}
