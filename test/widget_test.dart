// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:cam_new/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';


void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(MyApp());

    // Use the Key to find the widget
    final counterFinder = find.byKey(const ValueKey('counterText'));
    
    // Check that the widget is present and displays '0' initially
    expect(counterFinder, findsOneWidget);
    expect((tester.widget(counterFinder) as Text).data, '0');

    // Tap the '+' icon and trigger a frame.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    // Verify that the widget now displays '1'
    expect((tester.widget(counterFinder) as Text).data, '1');
  });
}
