import 'package:ironpulse/core/theme/seasonal_theme/season_theme.dart';

// Gym Settings screen-ile options-um seasonal theme preferences-um hold cheyyunna immutable data model.
class SettingsModel {
  final String gymName;
  final String gymLogoLabel;
  final double monthlyBaseRate;
  final bool reAdmissionRule;
  final bool isLockEnabled;
  final DateTime? lastBackupAt;
  final SeasonThemeMode seasonThemeMode;
  final SeasonThemeMode? lastFestiveThemeMode;

  // Settings fields ellaam clean default values-ode initialize cheyyanulla const constructor.
  const SettingsModel({
    this.gymName = 'IRON PULSE GYM',
    this.gymLogoLabel = 'Dumbbell Shield',
    this.monthlyBaseRate = 1000.0,
    this.reAdmissionRule = true,
    this.isLockEnabled = true,
    this.lastBackupAt,
    this.seasonThemeMode = SeasonThemeMode.auto,
    this.lastFestiveThemeMode,
  });

  // Puthiya values pass cheythu SettingsModel-inte immutable updated copy undakkan.
  SettingsModel copyWith({
    String? gymName,
    String? gymLogoLabel,
    double? monthlyBaseRate,
    bool? reAdmissionRule,
    bool? isLockEnabled,
    DateTime? lastBackupAt,
    bool clearLastBackupAt = false,
    SeasonThemeMode? seasonThemeMode,
    SeasonThemeMode? lastFestiveThemeMode,
    bool clearLastFestiveThemeMode = false,
  }) {
    return SettingsModel(
      gymName: gymName ?? this.gymName,
      gymLogoLabel: gymLogoLabel ?? this.gymLogoLabel,
      monthlyBaseRate: monthlyBaseRate ?? this.monthlyBaseRate,
      reAdmissionRule: reAdmissionRule ?? this.reAdmissionRule,
      isLockEnabled: isLockEnabled ?? this.isLockEnabled,
      lastBackupAt:
          clearLastBackupAt ? null : (lastBackupAt ?? this.lastBackupAt),
      seasonThemeMode: seasonThemeMode ?? this.seasonThemeMode,
      lastFestiveThemeMode: clearLastFestiveThemeMode
          ? null
          : (lastFestiveThemeMode ?? this.lastFestiveThemeMode),
    );
  }

  // SettingsModel fields Hive settingsBox map keys aakki serialize cheyyan.
  Map<String, dynamic> toMap() {
    return {
      'gym_name': gymName,
      'gym_logo_label': gymLogoLabel,
      'default_monthly_rate': monthlyBaseRate,
      're_admission_rule': reAdmissionRule,
      'is_lock_enabled': isLockEnabled,
      'last_backup_at': lastBackupAt?.toIso8601String(),
      'season_theme_mode': seasonThemeMode.name,
      'last_festive_theme_mode': lastFestiveThemeMode?.name,
    };
  }

  // Stored map-il ninnu null-safe defaults-ode SettingsModel deserialize cheyyan.
  factory SettingsModel.fromMap(Map<dynamic, dynamic> map) {
    final rawGymName = (map['gym_name'] ?? '').toString().trim();
    final rawLogoLabel = (map['gym_logo_label'] ?? '').toString().trim();
    final rawRate = map['default_monthly_rate'];
    final double parsedRate = rawRate is num
        ? rawRate.toDouble()
        : (double.tryParse((rawRate ?? '').toString().trim()) ?? 1000.0);

    final rawBackupAt = map['last_backup_at'];
    DateTime? parsedBackupAt;
    if (rawBackupAt is DateTime) {
      parsedBackupAt = rawBackupAt;
    } else if (rawBackupAt != null) {
      parsedBackupAt = DateTime.tryParse(rawBackupAt.toString().trim());
    }

    final rawMode = map['season_theme_mode']?.toString();
    final SeasonThemeMode resolvedMode =
        SeasonThemeConfig.modeFromStorage(rawMode);

    final rawFestive =
        (map['last_festive_theme_mode'] ?? '').toString().trim().toLowerCase();
    final SeasonThemeMode? parsedLastFestive = parseFestiveMode(rawFestive);

    return SettingsModel(
      gymName: rawGymName.isNotEmpty ? rawGymName : 'IRON PULSE GYM',
      gymLogoLabel: rawLogoLabel.isNotEmpty ? rawLogoLabel : 'Dumbbell Shield',
      monthlyBaseRate: parsedRate > 0 ? parsedRate : 1000.0,
      reAdmissionRule: map['re_admission_rule'] == null
          ? true
          : map['re_admission_rule'] == true,
      isLockEnabled: map['is_lock_enabled'] == null
          ? true
          : map['is_lock_enabled'] == true,
      lastBackupAt: parsedBackupAt,
      seasonThemeMode: resolvedMode,
      lastFestiveThemeMode: parsedLastFestive,
    );
  }

  // String-il ninnum festive SeasonThemeMode (christmas, onam, eid mathram) nullable aayi parse cheyyan.
  static SeasonThemeMode? parseFestiveMode(String? rawValue) {
    final normalized = (rawValue ?? '').trim().toLowerCase();
    switch (normalized) {
      case 'christmas':
        return SeasonThemeMode.christmas;
      case 'onam':
        return SeasonThemeMode.onam;
      case 'eid':
        return SeasonThemeMode.eid;
      default:
        return null;
    }
  }
}
