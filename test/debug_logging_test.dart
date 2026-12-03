import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_ledger/blocs/preferences/preferences_bloc.dart';
import 'package:universal_ledger/screens/settings/about_settings_screen.dart';
import 'package:universal_ledger/services/logging/app_logger.dart';
import 'package:universal_ledger/services/preferences/preferences_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Debug Logging & Support Email', () {
    test('debugLoggingEnabled defaults to false and persists changes', () async {
      expect(await PreferencesService.getDebugLoggingEnabled(), isFalse);

      await PreferencesService.setDebugLoggingEnabled(true);
      expect(await PreferencesService.getDebugLoggingEnabled(), isTrue);

      await PreferencesService.setDebugLoggingEnabled(false);
      expect(await PreferencesService.getDebugLoggingEnabled(), isFalse);
    });

    test('buildSupportEmailUri targets nikheshtheguy@gmail.com with subject and draft body', () {
      final uri = AppLogger.instance.buildSupportEmailUri();
      expect(uri.scheme, 'mailto');
      expect(uri.path, 'nikheshtheguy@gmail.com');

      final query = uri.query;
      expect(query, contains('subject='));
      expect(Uri.decodeComponent(query), contains('[Vidha Bug Report]'));
      expect(Uri.decodeComponent(query), contains('What happened?'));
      expect(Uri.decodeComponent(query), contains('Steps to reproduce'));
      expect(Uri.decodeComponent(query), contains('Device & App Info'));
      expect(Uri.decodeComponent(query).toLowerCase(), isNot(contains('nikhesh')));
    });

    testWidgets('AboutSettingsScreen shows Debug Logging toggle disabled by default', (tester) async {
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        BlocProvider(
          create: (_) => PreferencesBloc(),
          child: const MaterialApp(
            home: AboutSettingsScreen(),
          ),
        ),
      );
      await tester.pump();

      final switchFinder = find.byKey(const Key('about_debug_logging_switch'));
      expect(switchFinder, findsOneWidget);

      final switchTile = tester.widget<SwitchListTile>(switchFinder);
      expect(switchTile.value, isFalse);

      expect(find.byKey(const Key('about_save_logs_button')), findsNothing);
      expect(find.byKey(const Key('about_clear_logs_button')), findsOneWidget);
      expect(find.byKey(const Key('about_report_button')), findsOneWidget);
    });
  });
}
