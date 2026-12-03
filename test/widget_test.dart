import 'package:flutter_test/flutter_test.dart';
import 'package:ironpulse/core/routes/app_routes.dart';
import 'package:ironpulse/main.dart';

void main() {
  testWidgets('Renders dashboard smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(initialRoute: AppRoutes.dashboard));

    expect(find.text('IRON PULSE GYM'), findsOneWidget);
  });
}
