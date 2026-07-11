import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:mbk_parent_portal/theme/aurora_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Theme configuration', () {
    testWidgets('auroraLightTheme creates a valid ThemeData',
        (WidgetTester tester) async {
      final theme = auroraLightTheme();
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme, isNotNull);
    });

    testWidgets('auroraDarkTheme creates a valid ThemeData',
        (WidgetTester tester) async {
      final theme = auroraDarkTheme();
      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme, isNotNull);
    });

    testWidgets('basic MaterialApp renders with aurora theme',
        (WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: auroraLightTheme(),
        home: const Scaffold(
          body: Text('Hello MBK'),
        ),
      ));

      expect(find.text('Hello MBK'), findsOneWidget);
    });
  });
}
