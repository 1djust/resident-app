import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_in/widgets/buttons/app_button.dart';

void main() {
  testWidgets('AppButton renders correctly', (WidgetTester tester) async {
    // Build AppButton
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AppButton(text: 'Test Button', onPressed: () {}),
          ),
        ),
      ),
    );

    // Verify button exists
    expect(find.text('Test Button'), findsOneWidget);
    expect(find.byType(AppButton), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });
}
