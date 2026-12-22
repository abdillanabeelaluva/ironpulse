import 'package:flutter/material.dart';
import 'seasonal_theme/season_theme.dart';

export 'seasonal_theme/season_theme.dart';

// App-inte base matte-black, card, semantic colors constant aayi hold cheyyunna class.
class AppColors {
  static const Color background = Color(0xFF0D0D0D); // Matte Black
  static const Color cardSurface = Color(0xFF1A1A1A); // Dark Card
  static const Color border = Color(0xFF2A2A2A); // Subtle Border
  static const Color primaryOrange = Color(0xFFFF6B00); // Vibrant Orange
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFF9E9E9E);
  static const Color successGreen = Color(0xFF25D366);
  static const Color errorRed = Color(0xFFE53935);
}

// Active seasonal palette anusarichu dynamic dark ThemeData provide cheyyunna class.
class AppTheme {
  static final ValueNotifier<SeasonTheme> seasonTheme =
      SeasonThemeConfig.seasonTheme;
  static final ValueNotifier<SeasonThemeMode> seasonMode =
      SeasonThemeConfig.seasonMode;

  // Puthiya SeasonThemeMode global theme state-il apply cheyyan.
  static void applySeasonMode(SeasonThemeMode mode) =>
      SeasonThemeConfig.applyMode(mode);

  // Currently active season-inu match cheyyunna ThemeData return cheyyan (backward-compatible).
  static ThemeData get darkTheme => themeFor(seasonTheme.value);

  // Oru SeasonTheme-inu match aaya colors, card tint, border, ThemeExtension-ode ThemeData build cheyyan.
  static ThemeData themeFor(SeasonTheme season) {
    final palette = SeasonThemeConfig.paletteFor(season);
    final Color surfaceCard =
        palette.isFestive ? palette.cardTint : AppColors.cardSurface;
    final Color surfaceBorder =
        palette.isFestive ? palette.borderHighlight : AppColors.border;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: palette.primary,
      dividerColor: surfaceBorder,
      iconTheme: IconThemeData(color: palette.primary),
      colorScheme: ColorScheme.dark(
        primary: palette.primary,
        secondary: palette.secondary,
        surface: surfaceCard,
        error: AppColors.errorRed,
        onPrimary: AppColors.textPrimary,
        onSecondary: AppColors.textPrimary,
        onSurface: AppColors.textPrimary,
        onError: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: surfaceBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceCard,
        hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: surfaceBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: surfaceBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.errorRed),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[
        SeasonThemeConfig.extensionFor(season),
      ],
    );
  }
}