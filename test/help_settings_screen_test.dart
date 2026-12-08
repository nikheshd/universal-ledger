import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/screens/settings/help_settings_screen.dart';
import 'package:universal_ledger/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestScreen(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    );
  }

  group('HelpSettingsScreen Tests', () {
    testWidgets('renders Help & Guides header, filter chips, and topics without search bar', (tester) async {
      await tester.pumpWidget(buildTestScreen(const HelpSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Help & Guides'), findsOneWidget);
      // Search bar is removed
      expect(find.byType(TextField), findsNothing);
      expect(find.text('All Guides'), findsOneWidget);
      expect(find.text('Categories & Custom Fields'), findsOneWidget);

      // Scroll to Goals
      await tester.scrollUntilVisible(
        find.text('Goals, Metrics & Target Conditions'),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Goals, Metrics & Target Conditions'), findsOneWidget);
    });

    testWidgets('tapping filter chip filters by category', (tester) async {
      await tester.pumpWidget(buildTestScreen(const HelpSettingsScreen()));
      await tester.pumpAndSettle();

      // Tap 'Goals' chip
      await tester.tap(find.text('Goals'));
      await tester.pumpAndSettle();

      expect(find.text('Goals, Metrics & Target Conditions'), findsOneWidget);
      expect(find.text('Categories & Custom Fields'), findsNothing);
    });

    testWidgets('deep link initialTopicId pre-selects and expands topic without visual map', (tester) async {
      await tester.pumpWidget(
        buildTestScreen(
          const HelpSettingsScreen(initialTopicId: 'goals'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Goals, Metrics & Target Conditions'), findsOneWidget);
      // Step-by-step guide is expanded
      expect(find.text('Step-by-Step Guide'), findsOneWidget);
      // Visual map and element pointers are completely removed
      expect(find.text('Visual Map & Interface Elements'), findsNothing);
      expect(find.text('UI Element Pointers'), findsNothing);
      expect(find.byIcon(Icons.lightbulb_outline_rounded), findsWidgets);
    });

    testWidgets('expanding topic shows step-by-step guides, tips, and clarifications', (tester) async {
      await tester.pumpWidget(buildTestScreen(const HelpSettingsScreen()));
      await tester.pumpAndSettle();

      // Categories is expanded by default
      expect(find.text('Step-by-Step Guide'), findsOneWidget);
      expect(find.text('Visual Map & Interface Elements'), findsNothing);
      expect(find.text('UI Element Pointers'), findsNothing);
      expect(find.text('Define Custom Numeric & Duration Fields'), findsOneWidget);
      expect(find.text('Tag Management & Badges'), findsOneWidget);
    });
  });
}
