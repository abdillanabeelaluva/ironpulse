import 'package:flutter/material.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/theme/app_theme.dart';
import 'package:ironpulse/core/widgets/widgets.dart';
import 'package:ironpulse/features/settings/controllers/settings_controller.dart';

// App thudangumpol Hive database, saved seasonal theme, root widget enniva initialize cheyyan.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveService.init();

  // Single SettingsController instance create cheythu saved seasonal theme startup-il apply cheyyunnu.
  final settingsController = SettingsController();
  await settingsController.loadAndApplySeasonTheme();
  AppRoutes.setSettingsController(settingsController);

  runApp(MyApp(settingsController: settingsController));
}

// Reactive seasonal theme-um global Christmas overlays-um wrap cheyyunna root MaterialApp widget.
class MyApp extends StatelessWidget {
  final String initialRoute;
  final SettingsController? settingsController;

  const MyApp({
    super.key,
    this.initialRoute = AppRoutes.splash,
    this.settingsController,
  });

  // AppTheme.seasonTheme listen cheythu dynamic ThemeData-um global festive overlays-um build cheyyan.
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SeasonTheme>(
      valueListenable: AppTheme.seasonTheme,
      builder: (context, currentSeason, _) {
        return MaterialApp(
          title: 'IronPulse Gym',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.themeFor(currentSeason),
          // Phone font scale clamp cheythum Christmas mode-il mathram global overlays render cheythum builder wrap cheyyunnu.
          builder: (context, child) {
            final scaledChild = MediaQuery.withClampedTextScaling(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.25,
              child: child ?? const SizedBox.shrink(),
            );

            if (currentSeason != SeasonTheme.christmas) {
              return scaledChild;
            }

            return Stack(
              children: [
                scaledChild,
                const Positioned.fill(child: SnowfallOverlay()),
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: FairyLightsCorner(),
                ),
                const Positioned(
                  bottom: 88,
                  right: 14,
                  child: SantaFloatingBadge(),
                ),
              ],
            );
          },
          initialRoute: initialRoute,
          routes: settingsController != null
              ? AppRoutes.buildRoutes(settingsController)
              : AppRoutes.routes,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        );
      },
    );
  }
}
