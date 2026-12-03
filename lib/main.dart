import 'package:flutter/material.dart';
import 'package:ironpulse/core/database/hive_service.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/core/theme/app_theme.dart';

// App thudangumpol Hive database initialize cheythu Splash screen-il ninnu start cheyyanulla main function.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  final String initialRoute;

  const MyApp({super.key, this.initialRoute = AppRoutes.splash});

  // Appinte theme, routes, initialRoute okke set cheythu MaterialApp build cheyyan.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IronPulse Gym',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      initialRoute: initialRoute,
      routes: AppRoutes.routes,
    );
  }
}
