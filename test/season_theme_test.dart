import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/settings/controllers/settings_controller.dart';
import 'package:ironpulse/features/settings/models/settings_model.dart';
import 'package:ironpulse/features/settings/views/settings_screen.dart';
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
    await HiveService.settingsBox.clear();
    AppTheme.applySeasonMode(SeasonThemeMode.normal);
  });

  tearDownAll(() async {
    await Hive.close();
  });

  test('SeasonThemeConfig date detection, palettes, ThemeExtension lerp, and storage parsing work accurately', () {
    expect(
      SeasonThemeConfig.detectSeasonFromDate(DateTime(2026, 12, 14)),
      SeasonTheme.normal,
    );
    expect(
      SeasonThemeConfig.detectSeasonFromDate(DateTime(2026, 12, 15)),
      SeasonTheme.christmas,
    );
    expect(
      SeasonThemeConfig.detectSeasonFromDate(DateTime(2026, 12, 25)),
      SeasonTheme.christmas,
    );
    expect(
      SeasonThemeConfig.detectSeasonFromDate(DateTime(2026, 12, 31)),
      SeasonTheme.christmas,
    );
    expect(
      SeasonThemeConfig.detectSeasonFromDate(DateTime(2027, 1, 1)),
      SeasonTheme.normal,
    );

    expect(SeasonThemeConfig.modeFromStorage(null), SeasonThemeMode.auto);
    expect(SeasonThemeConfig.modeFromStorage(''), SeasonThemeMode.auto);
    expect(SeasonThemeConfig.modeFromStorage('unknown'), SeasonThemeMode.auto);
    expect(SeasonThemeConfig.modeFromStorage('christmas'), SeasonThemeMode.christmas);
    expect(SeasonThemeConfig.modeFromStorage('ONAM'), SeasonThemeMode.onam);
    expect(SeasonThemeConfig.modeFromStorage('eid'), SeasonThemeMode.eid);
    expect(SeasonThemeConfig.modeFromStorage('normal'), SeasonThemeMode.normal);

    final normal = SeasonThemeConfig.paletteFor(SeasonTheme.normal);
    expect(normal.primary, const Color(0xFFFF6B00));
    expect(normal.secondary, const Color(0xFFFF6B00));
    expect(normal.borderHighlight, const Color(0xFF2A2A2A));
    expect(normal.cardTint, const Color(0xFF1A1A1A));
    expect(normal.badgeEmoji, isNull);
    expect(normal.isFestive, isFalse);

    final christmas = SeasonThemeConfig.paletteFor(SeasonTheme.christmas);
    expect(christmas.primary, const Color(0xFFDC2626));
    expect(christmas.secondary, const Color(0xFF16A34A));
    expect(christmas.borderHighlight, const Color(0xFF4B1F24));
    expect(christmas.cardTint, const Color(0xFF1E1718));
    expect(christmas.badgeEmoji, '🎅');
    expect(christmas.isFestive, isTrue);

    final onam = SeasonThemeConfig.paletteFor(SeasonTheme.onam);
    expect(onam.primary, const Color(0xFFF59E0B));
    expect(onam.secondary, const Color(0xFFD97706));
    expect(onam.borderHighlight, const Color(0xFF4D3B14));
    expect(onam.cardTint, const Color(0xFF1E1B14));
    expect(onam.badgeEmoji, '🌼');
    expect(onam.isFestive, isTrue);

    final eid = SeasonThemeConfig.paletteFor(SeasonTheme.eid);
    expect(eid.primary, const Color(0xFF10B981));
    expect(eid.secondary, const Color(0xFFFBBF24));
    expect(eid.borderHighlight, const Color(0xFF144336));
    expect(eid.cardTint, const Color(0xFF141E1B));
    expect(eid.badgeEmoji, '🌙');
    expect(eid.isFestive, isTrue);

    final normalExt = SeasonThemeConfig.extensionFor(SeasonTheme.normal);
    final christmasExt = SeasonThemeConfig.extensionFor(SeasonTheme.christmas);
    final midLerp = normalExt.lerp(christmasExt, 0.5);
    expect(midLerp.season, SeasonTheme.christmas);
    final copiedExt = normalExt.copyWith(badgeEmoji: '🎄', clearBadgeEmoji: false);
    expect(copiedExt.badgeEmoji, '🎄');
    expect(copiedExt.copyWith(clearBadgeEmoji: true).badgeEmoji, isNull);

    final normalTheme = AppTheme.themeFor(SeasonTheme.normal);
    expect(normalTheme.colorScheme.primary, AppColors.primaryOrange);
    expect(normalTheme.cardTheme.color, AppColors.cardSurface);
  });

  test('SettingsModel defaults, copyWith, toMap, and fromMap serialize cleanly', () {
    const defaults = SettingsModel();
    expect(defaults.gymName, 'IRON PULSE GYM');
    expect(defaults.gymLogoLabel, 'Dumbbell Shield');
    expect(defaults.monthlyBaseRate, 1000.0);
    expect(defaults.reAdmissionRule, isTrue);
    expect(defaults.isLockEnabled, isTrue);
    expect(defaults.lastBackupAt, isNull);
    expect(defaults.seasonThemeMode, SeasonThemeMode.auto);
    expect(defaults.lastFestiveThemeMode, isNull);

    final backupTime = DateTime(2026, 12, 17, 10, 0);
    final modified = defaults.copyWith(
      gymName: 'IRON PULSE PRO',
      monthlyBaseRate: 1500,
      reAdmissionRule: false,
      isLockEnabled: false,
      lastBackupAt: backupTime,
      seasonThemeMode: SeasonThemeMode.eid,
      lastFestiveThemeMode: SeasonThemeMode.eid,
    );

    final map = modified.toMap();
    final roundTripped = SettingsModel.fromMap(map);
    expect(roundTripped.gymName, 'IRON PULSE PRO');
    expect(roundTripped.monthlyBaseRate, 1500);
    expect(roundTripped.reAdmissionRule, isFalse);
    expect(roundTripped.isLockEnabled, isFalse);
    expect(roundTripped.lastBackupAt, backupTime);
    expect(roundTripped.seasonThemeMode, SeasonThemeMode.eid);
    expect(roundTripped.lastFestiveThemeMode, SeasonThemeMode.eid);

    final cleared = modified.copyWith(
      clearLastBackupAt: true,
      clearLastFestiveThemeMode: true,
    );
    expect(cleared.lastBackupAt, isNull);
    expect(cleared.lastFestiveThemeMode, isNull);
  });

  test('SettingsController loads, persists, and toggles Seasonal Theme modes in Hive only', () async {
    final controller = SettingsController();

    expect(controller.labelForMode(SeasonThemeMode.auto), 'Auto (Date Based)');
    expect(controller.labelForMode(SeasonThemeMode.normal), 'Normal (Default)');
    expect(controller.labelForMode(SeasonThemeMode.christmas), 'Christmas');
    expect(controller.labelForMode(SeasonThemeMode.onam), 'Onam');
    expect(controller.labelForMode(SeasonThemeMode.eid), 'Eid');

    // Empty Hive defaults to auto, then selecting Onam saves both active & last festive mode.
    await controller.setSeasonThemeMode(SeasonThemeMode.onam);
    expect(controller.activeSeason, SeasonTheme.onam);
    expect(controller.isSeasonalThemeEnabled, isTrue);
    expect(
      HiveService.settingsBox.get(HiveService.seasonThemeModeKey),
      'onam',
    );
    expect(
      HiveService.settingsBox.get(HiveService.lastFestiveThemeModeKey),
      'onam',
    );

    // Toggling OFF applies normal while preserving last_festive_theme_mode.
    await controller.toggleSeasonalTheme(false);
    expect(controller.activeSeason, SeasonTheme.normal);
    expect(controller.isSeasonalThemeEnabled, isFalse);
    expect(
      HiveService.settingsBox.get(HiveService.seasonThemeModeKey),
      'normal',
    );

    // Toggling ON restores the previous festival ('onam').
    await controller.toggleSeasonalTheme(true);
    expect(controller.activeSeason, SeasonTheme.onam);
    expect(controller.isSeasonalThemeEnabled, isTrue);

    // Reloading from Hive restores persisted mode cleanly.
    final reloaded = SettingsController();
    await HiveService.settingsBox.put(HiveService.seasonThemeModeKey, 'eid');
    await reloaded.loadAndApplySeasonTheme();
    expect(reloaded.currentMode, SeasonThemeMode.eid);
    expect(reloaded.activeSeason, SeasonTheme.eid);

    // Without saved festive history, toggle ON activates festive feedback cleanly.
    await HiveService.settingsBox.clear();
    final fresh = SettingsController();
    await fresh.loadAndApplySeasonTheme();
    await fresh.toggleSeasonalTheme(false);
    expect(fresh.isSeasonalThemeEnabled, isFalse);
    await fresh.toggleSeasonalTheme(true);
    expect(fresh.isSeasonalThemeEnabled, isTrue);
  });

  testWidgets(
      'SettingsScreen renders provided layout, toggles Seasonal Theme ON/OFF, selects modes, and updates MyApp overlays safely',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final controller = SettingsController();
    await controller.setSeasonThemeMode(SeasonThemeMode.normal);
    AppRoutes.setSettingsController(controller);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.25)),
        child: MyApp(
          initialRoute: AppRoutes.settings,
          settingsController: controller,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify all provided Settings UI items and zero festive overlays in Normal mode.
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Gym Settings'), findsOneWidget);
    expect(find.text('IRON PULSE GYM • Security & Backup'), findsOneWidget);
    expect(find.text('Edit Gym Name & Logo'), findsOneWidget);
    expect(find.text('IRON PULSE GYM • Dumbbell Shield'), findsOneWidget);
    expect(find.text('Monthly Base Rate (₹1,000)'), findsOneWidget);
    expect(find.text('3-Month Non-Payment Re-Admission Rule'), findsOneWidget);
    expect(find.text('App Lock (Phone Fingerprint / PIN / Pattern)'), findsOneWidget);
    expect(find.text('Seasonal Theme'), findsOneWidget);
    expect(find.text('Data & Backup'), findsOneWidget);
    expect(find.text('Export Local Backup'), findsOneWidget);
    expect(find.text('Restore Backup'), findsOneWidget);
    expect(
      find.text('Export 12-Month Report & Offline Backup (.zip / PDF)'),
      findsOneWidget,
    );
    expect(find.byType(SnowfallOverlay), findsNothing);
    expect(find.byType(FairyLightsCorner), findsNothing);
    expect(find.byType(SantaFloatingBadge), findsNothing);

    // Tap Seasonal Theme switch ON -> turns Christmas active and mounts global overlays.
    final switches = find.byType(Switch);
    expect(switches, findsNWidgets(3));
    await tester.ensureVisible(switches.last);
    await tester.pumpAndSettle();
    await tester.tap(switches.last);
    await tester.pump(const Duration(milliseconds: 150));

    expect(controller.activeSeason, SeasonTheme.christmas);
    expect(find.byType(SnowfallOverlay), findsOneWidget);
    expect(find.byType(FairyLightsCorner), findsOneWidget);
    expect(find.byType(SantaFloatingBadge), findsOneWidget);

    // Open Seasonal Theme picker bottom sheet and choose Onam.
    await tester.ensureVisible(find.text('Seasonal Theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.text('Seasonal Theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Choose Seasonal Theme'), findsOneWidget);

    await tester.ensureVisible(find.text('Onam'));
    await tester.pump();
    await tester.tap(find.text('Onam'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(controller.activeSeason, SeasonTheme.onam);
    expect(find.byType(SnowfallOverlay), findsNothing);
    expect(find.text('🌼'), findsOneWidget);

    // Toggle Seasonal Theme OFF -> cleanly returns to Normal dark theme.
    await tester.ensureVisible(find.byType(Switch).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    expect(controller.activeSeason, SeasonTheme.normal);
    expect(find.byType(SnowfallOverlay), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Navigating from Dashboard to Settings reuses shared SettingsController and updates Dashboard theme/overlays globally',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final sharedController = SettingsController();
    await sharedController.setSeasonThemeMode(SeasonThemeMode.normal);
    AppRoutes.setSettingsController(sharedController);

    await tester.pumpWidget(
      MyApp(
        initialRoute: AppRoutes.dashboard,
        settingsController: sharedController,
      ),
    );
    await tester.pumpAndSettle();

    final normalFab =
        tester.widget<FloatingActionButton>(find.byType(FloatingActionButton));
    expect(normalFab.backgroundColor, const Color(0xFFFF6B00));
    expect(find.byType(SnowfallOverlay), findsNothing);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);

    await tester.tap(find.text('Seasonal Theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Christmas'));
    await tester.pump(const Duration(milliseconds: 250));

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump(const Duration(milliseconds: 300));

    final christmasFab =
        tester.widget<FloatingActionButton>(find.byType(FloatingActionButton));
    expect(christmasFab.backgroundColor, const Color(0xFFDC2626));
    expect(find.byType(SnowfallOverlay), findsOneWidget);
    expect(find.byType(FairyLightsCorner), findsOneWidget);
    expect(find.byType(SantaFloatingBadge), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
