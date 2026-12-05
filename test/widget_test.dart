import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/main.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('ironpulse_test_');
    Hive.init(tempDir.path);
    await Future.wait([
      Hive.openBox<dynamic>(HiveService.settingsBoxName),
      Hive.openBox<dynamic>(HiveService.membersBoxName),
      Hive.openBox<dynamic>(HiveService.paymentsBoxName),
      Hive.openBox<dynamic>(HiveService.trainersBoxName),
      Hive.openBox<dynamic>(HiveService.attendanceBoxName),
      Hive.openBox<dynamic>(HiveService.expensesBoxName),
    ]);
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  testWidgets('Renders dashboard smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.dashboard));

    expect(find.text('IRON PULSE GYM'), findsOneWidget);
    expect(find.text('0 Active Members • Offline'), findsOneWidget);
    expect(find.text('No fees expiring in the next 3 days'), findsOneWidget);
  });
}
