// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:braintask/main.dart';

void main() {
  testWidgets('EduMate app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const EduMateApp());

    // Verify that the app builds without errors
    // The app will show SplashScreen initially due to async initialization
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
