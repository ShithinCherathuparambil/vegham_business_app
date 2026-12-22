import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vegham_business_app/core/di/injection.dart';
import 'package:vegham_business_app/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('logs in with shithincp@gmail.com and Pass@1234', (tester) async {
    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {}
    await Hive.initFlutter();
    await configureDependencies();

    await tester.pumpWidget(const VeghamBusinessApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    final emailField = find.widgetWithText(TextFormField, 'Email address');
    final passwordField = find.widgetWithText(TextFormField, 'Password');

    expect(emailField, findsOneWidget);
    expect(passwordField, findsOneWidget);

    await tester.enterText(emailField, 'shithincp@gmail.com');
    await tester.enterText(passwordField, 'Pass@1234');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle(const Duration(seconds: 5));

    expect(find.text('Sign In'), findsNothing);
  });
}
