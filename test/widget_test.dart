import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cafe_app/pages/login_page.dart';

void main() {
  testWidgets('Login page elements smoke test', (WidgetTester tester) async {
    // Build the login page.
    await tester.pumpWidget(const MaterialApp(
      home: LoginPage(),
    ));

    // Verify that the welcome text is displayed.
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Ready for another productive session?'), findsOneWidget);

    // Verify that the local cafe icon is present.
    expect(find.byIcon(Icons.local_cafe), findsOneWidget);
  });
}
