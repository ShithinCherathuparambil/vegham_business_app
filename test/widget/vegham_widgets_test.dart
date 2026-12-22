import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vegham_business_app/core/theme/app_theme.dart';
import 'package:vegham_business_app/core/widgets/vegham_widgets.dart';

void main() {
  testWidgets('renders VeghamWordmark, StatusChip, MetricTile, AsyncSubmitButton',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Column(
            children: [
              const VeghamWordmark(),
              const StatusChip(label: 'Active', tone: StatusTone.success),
              const MetricTile(label: 'Total', value: '12'),
              AsyncSubmitButton(
                label: 'Save',
                isLoading: false,
                onPressed: () => tapped = true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('VEGHAM'), findsOneWidget);
    expect(find.text('BUSINESS'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    await tester.tap(find.text('Save'));
    expect(tapped, isTrue);
  });
}
