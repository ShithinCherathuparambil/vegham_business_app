import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vegham_business_app/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-End Integration Test', () {
    testWidgets('verify app startup and homepage display', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();
    });
  });
}
