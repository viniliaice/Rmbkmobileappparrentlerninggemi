import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mbk_parent_portal/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('MBK Parent Portal E2E', () {
    testWidgets('app launches and shows splash screen', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Splash screen should show logo or loading indicator
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('login screen has email and password fields', (tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Should navigate to login if not authenticated
      expect(find.byType(TextFormField), findsAtLeastNWidgets(2));

      // Verify email field exists
      final emailField = find.widgetWithText(TextFormField, 'Email');
      expect(emailField, findsOneWidget);

      // Verify password field exists
      final passwordField = find.widgetWithText(TextFormField, 'Password');
      expect(passwordField, findsOneWidget);
    });

    testWidgets('login validation rejects empty fields', (tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Tap sign in without entering anything
      final signInButton = find.text('Sign In');
      expect(signInButton, findsOneWidget);
      await tester.tap(signInButton);
      await tester.pumpAndSettle();

      // Validation errors should appear
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('login validation rejects invalid email', (tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Enter invalid email
      final emailField = find.widgetWithText(TextFormField, 'Email');
      await tester.enterText(emailField, 'not-an-email');
      await tester.pump();

      // Enter password
      final passwordField = find.widgetWithText(TextFormField, 'Password');
      await tester.enterText(passwordField, 'somepassword');
      await tester.pump();

      // Tap sign in
      final signInButton = find.text('Sign In');
      await tester.tap(signInButton);
      await tester.pumpAndSettle();

      // Should show email validation error
      expect(find.text('Please enter a valid email'), findsOneWidget);
    });

    testWidgets('tapping forgot password shows coming soon', (tester) async {
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 2));

      final forgotButton = find.text('Forgot?');
      expect(forgotButton, findsOneWidget);
      await tester.tap(forgotButton);
      await tester.pumpAndSettle();

      expect(find.text('Password reset coming soon'), findsOneWidget);
    });
  });
}
