import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders Arabic placeholder', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('دور الفرقان')),
        ),
      ),
    );

    expect(find.text('دور الفرقان'), findsOneWidget);
  });
}
