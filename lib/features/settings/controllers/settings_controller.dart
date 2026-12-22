import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/services/backup_service.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/features/settings/models/settings_model.dart';

// Export/Restore operation result Settings UI-yil clean SnackBar kaanikkan return cheyyunna class.
class SettingsBackupActionResult {
  final bool isSuccess;
  final bool isCancelled;
  final String message;

  // SettingsBackupActionResult instance create cheyyanulla constructor.
  const SettingsBackupActionResult({
    required this.isSuccess,
    this.isCancelled = false,
    required this.message,
  });
}

// Settings screen-inu vendiya seasonal theme state, Hive persistence, offline backup/report logic manage cheyyunna controller.
class SettingsController extends ChangeNotifier {
  SettingsController({BackupService? backupService})
      : _backupService = backupService ?? const BackupService() {
    _attachSettingsListenerIfNeeded();
    _syncSettingsFromHive(notify: false);
  }

  final BackupService _backupService;
  SettingsModel _settings = const SettingsModel();
  bool _isBackupBusy = false;
  ValueListenable<Box<dynamic>>? _settingsListenable;
  bool _isDisposed = false;
  bool _suppressNextHiveSync = false;

  // Backup export/restore operation nadakkumpol true aakunna loading flag.
  bool get isBackupBusy => _isBackupBusy;

  // Settings Hive box listenable attach cheythu external backup restore / edits UI-il reflect cheyyan.
  void _attachSettingsListenerIfNeeded() {
    if (_isDisposed ||
        _settingsListenable != null ||
        !Hive.isBoxOpen(HiveService.settingsBoxName)) {
      return;
    }
    _settingsListenable = HiveService.settingsBox.listenable();
    _settingsListenable!.addListener(_onSettingsBoxChanged);
  }

  // Settings box external aayi maarumpol SettingsModel reload cheythu theme-um UI-um update cheyyan.
  void _onSettingsBoxChanged() {
    if (_isDisposed || _suppressNextHiveSync) return;
    _syncSettingsFromHive(notify: true);
  }

  // Hive settings_box-il ninnum gym profile, fee, lock, seasonal theme preferences ellam SettingsModel-il load cheyyan.
  void _syncSettingsFromHive({required bool notify}) {
    if (!Hive.isBoxOpen(HiveService.settingsBoxName)) return;
    final box = HiveService.settingsBox;
    final loaded = SettingsModel.fromMap(box.toMap());
    _settings = loaded.copyWith(
      lastBackupAt: loaded.lastBackupAt ?? _settings.lastBackupAt,
    );
    AppTheme.applySeasonMode(_settings.seasonThemeMode);
    if (notify && !_isDisposed) {
      notifyListeners();
    }
  }

  // Current immutable SettingsModel snapshot edukkan.
  SettingsModel get settings => _settings;

  // Currently selected SeasonThemeMode edukkan.
  SeasonThemeMode get currentMode => _settings.seasonThemeMode;

  // Currently applied active SeasonTheme edukkan.
  SeasonTheme get activeSeason => AppTheme.seasonTheme.value;

  // Festive seasonal theme active aano enn UI switch-inu vendi ariyan.
  bool get isSeasonalThemeEnabled => activeSeason != SeasonTheme.normal;

  // Top header subtitle string format cheyyan.
  String get gymSubtitle => '${_settings.gymName} • Security & Backup';

  // Edit Gym Name & Logo card subtitle format cheyyan.
  String get gymLogoSummary =>
      '${_settings.gymName} • ${_settings.gymLogoLabel}';

  // Monthly Base Rate card title comma-formatted rupee rate-ode edukkan.
  String get monthlyRateTitle =>
      'Monthly Base Rate (\u20B9${_formatWholeAmount(_settings.monthlyBaseRate)})';

  // Seasonal Theme tile subtitle current mode & active season anusarichu edukkan.
  String get seasonalThemeSubtitle {
    if (currentMode == SeasonThemeMode.auto) {
      return 'Auto (${_labelForSeason(activeSeason)})';
    }
    return labelForMode(currentMode);
  }

  // Active seasonal emoji badge (festive mathram) edukkan.
  String? get activeBadgeEmoji =>
      SeasonThemeConfig.paletteFor(activeSeason).badgeEmoji;

  // App start aakumpol allengil restore shesham Hive settings_box-il ninnum saved settings & season theme load cheythu apply cheyyan.
  Future<void> loadAndApplySeasonTheme() async {
    _attachSettingsListenerIfNeeded();
    if (Hive.isBoxOpen(HiveService.settingsBoxName)) {
      _syncSettingsFromHive(notify: true);
      return;
    }

    final mode = SeasonThemeConfig.modeFromStorage(null);
    _settings = _settings.copyWith(
      seasonThemeMode: mode,
      clearLastFestiveThemeMode: true,
    );
    AppTheme.applySeasonMode(mode);
    notifyListeners();
  }

  // Seasonal Theme switch ON/OFF cheyyumpol normal allenkil festive mode persist cheythu apply cheyyan.
  Future<void> toggleSeasonalTheme(bool enabled) async {
    if (!enabled) {
      await setSeasonThemeMode(SeasonThemeMode.normal);
      return;
    }

    SeasonThemeMode? savedFestive = _settings.lastFestiveThemeMode;
    if (savedFestive == null && Hive.isBoxOpen(HiveService.settingsBoxName)) {
      final rawFestive = HiveService.settingsBox
          .get(HiveService.lastFestiveThemeModeKey)
          ?.toString();
      savedFestive = SettingsModel.parseFestiveMode(rawFestive);
    }

    if (savedFestive != null) {
      await setSeasonThemeMode(savedFestive);
      return;
    }

    if (SeasonThemeConfig.detectSeasonFromDate() != SeasonTheme.normal) {
      await setSeasonThemeMode(SeasonThemeMode.auto);
      return;
    }

    // Current date festive allengilum switch ON cheyyumpol udane visible festive feedback kodukkan.
    await setSeasonThemeMode(SeasonThemeMode.christmas);
  }

  // User select cheytha SeasonThemeMode Hive-il save cheythu global theme update cheyyan.
  Future<void> setSeasonThemeMode(SeasonThemeMode mode) async {
    final bool isExplicitFestive = mode == SeasonThemeMode.christmas ||
        mode == SeasonThemeMode.onam ||
        mode == SeasonThemeMode.eid;

    if (Hive.isBoxOpen(HiveService.settingsBoxName)) {
      final box = HiveService.settingsBox;
      _suppressNextHiveSync = true;
      try {
        await box.put(HiveService.seasonThemeModeKey, mode.name);
        if (isExplicitFestive) {
          await box.put(HiveService.lastFestiveThemeModeKey, mode.name);
        }
      } finally {
        _suppressNextHiveSync = false;
      }
    }

    _settings = _settings.copyWith(
      seasonThemeMode: mode,
      lastFestiveThemeMode:
          isExplicitFestive ? mode : _settings.lastFestiveThemeMode,
    );
    AppTheme.applySeasonMode(mode);
    notifyListeners();
  }

  // UI picker-ilum subtitle-ilum kaanikkanulla human-readable mode label return cheyyan.
  String labelForMode(SeasonThemeMode mode) {
    switch (mode) {
      case SeasonThemeMode.auto:
        return 'Auto (Date Based)';
      case SeasonThemeMode.normal:
        return 'Normal (Default)';
      case SeasonThemeMode.christmas:
        return 'Christmas';
      case SeasonThemeMode.onam:
        return 'Onam';
      case SeasonThemeMode.eid:
        return 'Eid';
    }
  }

  // Active SeasonTheme enum value-nu matching readable display label edukkan.
  String _labelForSeason(SeasonTheme season) {
    switch (season) {
      case SeasonTheme.normal:
        return 'Normal';
      case SeasonTheme.christmas:
        return 'Christmas';
      case SeasonTheme.onam:
        return 'Onam';
      case SeasonTheme.eid:
        return 'Eid';
    }
  }

  // Export filename-nu current date YYYY_MM_DD format-il tharan.
  String _todayFileDateStamp([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}_${m}_$d';
  }

  // Ella populated Hive boxes-um JSON backup file aayi SAF vazhi export cheyyan.
  Future<SettingsBackupActionResult> exportLocalBackup() async {
    if (_isBackupBusy) {
      return const SettingsBackupActionResult(
        isSuccess: false,
        message: 'Another backup action is in progress.',
      );
    }
    _isBackupBusy = true;
    notifyListeners();
    try {
      final fileName = 'ironpulse_backup_${_todayFileDateStamp()}.json';
      final jsonContent = _backupService.buildBackupJson();
      final result = await _backupService.saveTextFile(
        fileName: fileName,
        mimeType: 'application/json',
        content: jsonContent,
      );

      if (result.status == BackupFileStatus.saved) {
        final now = DateTime.now();
        _settings = _settings.copyWith(lastBackupAt: now);
        notifyListeners();
        return SettingsBackupActionResult(
          isSuccess: true,
          message: 'Offline backup saved as $fileName',
        );
      }
      if (result.status == BackupFileStatus.cancelled) {
        return const SettingsBackupActionResult(
          isSuccess: false,
          isCancelled: true,
          message: 'Backup export cancelled.',
        );
      }
      return SettingsBackupActionResult(
        isSuccess: false,
        message: result.message,
      );
    } finally {
      _isBackupBusy = false;
      notifyListeners();
    }
  }

  // User pick cheytha JSON backup validate cheythu Hive boxes-ilekk safely restore cheyyan.
  Future<SettingsBackupActionResult> restoreLocalBackup() async {
    if (_isBackupBusy) {
      return const SettingsBackupActionResult(
        isSuccess: false,
        message: 'Another backup action is in progress.',
      );
    }
    _isBackupBusy = true;
    notifyListeners();
    try {
      final picked =
          await _backupService.pickTextFile(mimeType: 'application/json');
      if (picked.status == BackupFileStatus.cancelled) {
        return const SettingsBackupActionResult(
          isSuccess: false,
          isCancelled: true,
          message: 'Backup restore cancelled.',
        );
      }
      if (picked.status != BackupFileStatus.picked) {
        return SettingsBackupActionResult(
          isSuccess: false,
          message: picked.message,
        );
      }

      final parsed = _backupService.validateAndParseBackupJson(picked.content);
      if (parsed == null) {
        return const SettingsBackupActionResult(
          isSuccess: false,
          message:
              'Invalid or corrupted IronPulse backup file. Existing data untouched.',
        );
      }

      final restoreResult = await _backupService.restoreBackup(parsed);
      if (!restoreResult.isSuccess) {
        return SettingsBackupActionResult(
          isSuccess: false,
          message: restoreResult.message,
        );
      }

      await loadAndApplySeasonTheme();
      return SettingsBackupActionResult(
        isSuccess: true,
        message: restoreResult.message,
      );
    } finally {
      _isBackupBusy = false;
      notifyListeners();
    }
  }

  // 12-month real revenue/payout summary CSV file aayi SAF vazhi export cheyyan.
  Future<SettingsBackupActionResult> exportTwelveMonthReportCsv() async {
    if (_isBackupBusy) {
      return const SettingsBackupActionResult(
        isSuccess: false,
        message: 'Another backup action is in progress.',
      );
    }
    _isBackupBusy = true;
    notifyListeners();
    try {
      final fileName = 'ironpulse_12m_report_${_todayFileDateStamp()}.csv';
      final csvContent = _backupService.buildTwelveMonthReportCsv();
      final result = await _backupService.saveTextFile(
        fileName: fileName,
        mimeType: 'text/csv',
        content: csvContent,
      );

      if (result.status == BackupFileStatus.saved) {
        return SettingsBackupActionResult(
          isSuccess: true,
          message: '12-month CSV report saved as $fileName',
        );
      }
      if (result.status == BackupFileStatus.cancelled) {
        return const SettingsBackupActionResult(
          isSuccess: false,
          isCancelled: true,
          message: 'Report export cancelled.',
        );
      }
      return SettingsBackupActionResult(
        isSuccess: false,
        message: result.message,
      );
    } finally {
      _isBackupBusy = false;
      notifyListeners();
    }
  }

  // Rate double-ne Indian comma format string aakki format cheyyan.
  String _formatWholeAmount(double amount) {
    final rounded = amount < 0 ? 0 : amount.round();
    final digits = rounded.toString();
    if (digits.length <= 3) return digits;

    final lastThree = digits.substring(digits.length - 3);
    final rest = digits.substring(0, digits.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'\B(?=(\d{2})+(?!\d))'),
      (_) => ',',
    );
    return '$formattedRest,$lastThree';
  }

  // Controller close aakumpol settings_box Hive listener safely unsubscribe cheyyan.
  @override
  void dispose() {
    _isDisposed = true;
    _settingsListenable?.removeListener(_onSettingsBoxChanged);
    _settingsListenable = null;
    super.dispose();
  }
}
