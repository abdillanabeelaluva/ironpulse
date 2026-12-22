import 'package:flutter/material.dart';

// App-il support cheyyunna seasonal themes-inte enum values.
enum SeasonTheme {
  normal,
  christmas,
  onam,
  eid,
}

// Settings-il ninnum user select cheyyunna seasonal theme mode options.
enum SeasonThemeMode {
  auto,
  normal,
  christmas,
  onam,
  eid,
}

// Oru season-inu vendiya primary, secondary, border, card tint colors hold cheyyunna immutable palette.
class SeasonPalette {
  final SeasonTheme season;
  final Color primary;
  final Color secondary;
  final Color borderHighlight;
  final Color cardTint;
  final String? badgeEmoji;
  final bool isFestive;

  // Season palette fields ellaam const aayi initialize cheyyan.
  const SeasonPalette({
    required this.season,
    required this.primary,
    required this.secondary,
    required this.borderHighlight,
    required this.cardTint,
    required this.badgeEmoji,
    required this.isFestive,
  });
}

// ThemeData.extensions vazhi UI widgets-ilekk seasonal colors expose cheyyunna ThemeExtension.
class SeasonThemeColors extends ThemeExtension<SeasonThemeColors> {
  final SeasonTheme season;
  final Color accent;
  final Color secondaryAccent;
  final Color borderHighlight;
  final Color cardTint;
  final String? badgeEmoji;
  final bool isFestive;

  // SeasonThemeColors fields initialize cheyyanulla const constructor.
  const SeasonThemeColors({
    required this.season,
    required this.accent,
    required this.secondaryAccent,
    required this.borderHighlight,
    required this.cardTint,
    required this.badgeEmoji,
    required this.isFestive,
  });

  // Puthiya values pass cheythu SeasonThemeColors-inte copy undakkan.
  @override
  SeasonThemeColors copyWith({
    SeasonTheme? season,
    Color? accent,
    Color? secondaryAccent,
    Color? borderHighlight,
    Color? cardTint,
    String? badgeEmoji,
    bool clearBadgeEmoji = false,
    bool? isFestive,
  }) {
    return SeasonThemeColors(
      season: season ?? this.season,
      accent: accent ?? this.accent,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      borderHighlight: borderHighlight ?? this.borderHighlight,
      cardTint: cardTint ?? this.cardTint,
      badgeEmoji: clearBadgeEmoji ? null : (badgeEmoji ?? this.badgeEmoji),
      isFestive: isFestive ?? this.isFestive,
    );
  }

  // Theme transition cheyyumpol colors smooth aayi interpolate cheyyan.
  @override
  SeasonThemeColors lerp(
    covariant ThemeExtension<SeasonThemeColors>? other,
    double t,
  ) {
    if (other is! SeasonThemeColors) return this;
    return SeasonThemeColors(
      season: t < 0.5 ? season : other.season,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      secondaryAccent:
          Color.lerp(secondaryAccent, other.secondaryAccent, t) ??
              secondaryAccent,
      borderHighlight:
          Color.lerp(borderHighlight, other.borderHighlight, t) ??
              borderHighlight,
      cardTint: Color.lerp(cardTint, other.cardTint, t) ?? cardTint,
      badgeEmoji: t < 0.5 ? badgeEmoji : other.badgeEmoji,
      isFestive: t < 0.5 ? isFestive : other.isFestive,
    );
  }
}

// Active seasonal mode, date-based detection, palettes, global ValueNotifiers manage cheyyunna config class.
class SeasonThemeConfig {
  SeasonThemeConfig._();

  // Hive-il save cheythittulla allenkil auto select cheytha active mode notifier.
  static final ValueNotifier<SeasonThemeMode> seasonMode =
      ValueNotifier<SeasonThemeMode>(SeasonThemeMode.auto);

  // Active ThemeData-um global overlays-um drive cheyyunna current season notifier.
  static final ValueNotifier<SeasonTheme> seasonTheme =
      ValueNotifier<SeasonTheme>(detectSeasonFromDate());

  // Palette lookup table — oro season-inum consistent palette values return cheyyan.
  static const Map<SeasonTheme, SeasonPalette> _palettes = {
    SeasonTheme.normal: SeasonPalette(
      season: SeasonTheme.normal,
      primary: Color(0xFFFF6B00),
      secondary: Color(0xFFFF6B00),
      borderHighlight: Color(0xFF2A2A2A),
      cardTint: Color(0xFF1A1A1A),
      badgeEmoji: null,
      isFestive: false,
    ),
    SeasonTheme.christmas: SeasonPalette(
      season: SeasonTheme.christmas,
      primary: Color(0xFFDC2626),
      secondary: Color(0xFF16A34A),
      borderHighlight: Color(0xFF4B1F24),
      cardTint: Color(0xFF1E1718),
      badgeEmoji: '🎅',
      isFestive: true,
    ),
    SeasonTheme.onam: SeasonPalette(
      season: SeasonTheme.onam,
      primary: Color(0xFFF59E0B),
      secondary: Color(0xFFD97706),
      borderHighlight: Color(0xFF4D3B14),
      cardTint: Color(0xFF1E1B14),
      badgeEmoji: '🌼',
      isFestive: true,
    ),
    SeasonTheme.eid: SeasonPalette(
      season: SeasonTheme.eid,
      primary: Color(0xFF10B981),
      secondary: Color(0xFFFBBF24),
      borderHighlight: Color(0xFF144336),
      cardTint: Color(0xFF141E1B),
      badgeEmoji: '🌙',
      isFestive: true,
    ),
  };

  // Current date anusarichu auto-seasonal theme (Dec 15-31 Christmas) detect cheyyan.
  static SeasonTheme detectSeasonFromDate([DateTime? now]) {
    final dt = now ?? DateTime.now();
    if (dt.month == 12 && dt.day >= 15 && dt.day <= 31) {
      return SeasonTheme.christmas;
    }
    // Future auto hooks:
    // if (isOnamWindow(dt)) return SeasonTheme.onam;
    // if (isEidWindow(dt)) return SeasonTheme.eid;
    return SeasonTheme.normal;
  }

  // Selected SeasonThemeMode-il ninnu display cheyyenda SeasonTheme resolve cheyyan.
  static SeasonTheme resolveSeason(SeasonThemeMode mode, [DateTime? now]) {
    switch (mode) {
      case SeasonThemeMode.auto:
        return detectSeasonFromDate(now);
      case SeasonThemeMode.normal:
        return SeasonTheme.normal;
      case SeasonThemeMode.christmas:
        return SeasonTheme.christmas;
      case SeasonThemeMode.onam:
        return SeasonTheme.onam;
      case SeasonThemeMode.eid:
        return SeasonTheme.eid;
    }
  }

  // Mode-um resolved season-um global ValueNotifiers-il apply cheyyan.
  static void applyMode(SeasonThemeMode mode, [DateTime? now]) {
    seasonMode.value = mode;
    seasonTheme.value = resolveSeason(mode, now);
  }

  // Hive storage-il ninnu varunna string SeasonThemeMode aakki convert cheyyan (default auto).
  static SeasonThemeMode modeFromStorage(String? rawValue) {
    final normalized = (rawValue ?? '').trim().toLowerCase();
    for (final mode in SeasonThemeMode.values) {
      if (mode.name == normalized) {
        return mode;
      }
    }
    return SeasonThemeMode.auto;
  }

  // Oro SeasonTheme-inum corresponding SeasonPalette return cheyyan.
  static SeasonPalette paletteFor(SeasonTheme season) {
    return _palettes[season] ?? _palettes[SeasonTheme.normal]!;
  }

  // SeasonPalette-il ninnum ThemeExtension object build cheyyan.
  static SeasonThemeColors extensionFor(SeasonTheme season) {
    final palette = paletteFor(season);
    return SeasonThemeColors(
      season: palette.season,
      accent: palette.primary,
      secondaryAccent: palette.secondary,
      borderHighlight: palette.borderHighlight,
      cardTint: palette.cardTint,
      badgeEmoji: palette.badgeEmoji,
      isFestive: palette.isFestive,
    );
  }
}

// BuildContext vazhi active seasonal colors & flags easy aayi access cheyyanulla extension.
extension SeasonThemeContext on BuildContext {
  // Active SeasonThemeColors ThemeExtension (illel normal fallback) edukkan.
  SeasonThemeColors get seasonColors =>
      Theme.of(this).extension<SeasonThemeColors>() ??
      SeasonThemeConfig.extensionFor(SeasonTheme.normal);

  // Active theme-inte primary accent color edukkan.
  Color get accentColor => Theme.of(this).colorScheme.primary;

  // Currently festive season active aano enn check cheyyan.
  bool get isFestiveSeason => seasonColors.isFestive;

  // Currently Christmas theme active aano enn check cheyyan.
  bool get isChristmasSeason => seasonColors.season == SeasonTheme.christmas;
}
