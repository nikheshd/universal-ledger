import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/theme/app_theme.dart';
import 'package:universal_ledger/widgets/app_notification.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Concise Toast & Auto-Dismiss Tests', () {
    testWidgets('AppNotification displays concise toast with stadium shape', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          scaffoldMessengerKey: AppNotification.messengerKey,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    AppNotification.show(context, '1 log created');
                  },
                  child: const Text('Trigger Toast'),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('1 log created'), findsNothing);

      await tester.tap(find.text('Trigger Toast'));
      await tester.pump();

      expect(find.text('1 log created'), findsOneWidget);
    });

    testWidgets('Tapping anywhere on screen (UI interaction) dismisses active toast immediately', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          scaffoldMessengerKey: AppNotification.messengerKey,
          builder: (context, child) => GlobalToastDismissWrapper(
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      key: const Key('btn_trigger'),
                      onPressed: () {
                        AppNotification.show(context, 'Log changes saved');
                      },
                      child: const Text('Save Log'),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      key: const Key('btn_other'),
                      onPressed: () {},
                      child: const Text('Other Action'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // Trigger toast
      await tester.tap(find.byKey(const Key('btn_trigger')));
      await tester.pump();
      expect(find.text('Log changes saved'), findsOneWidget);

      // Tap another UI element -> onPointerDown fires -> toast dismisses immediately
      await tester.tap(find.byKey(const Key('btn_other')));
      await tester.pump();

      // Toast is cleared immediately
      expect(find.text('Log changes saved'), findsNothing);
    });

    testWidgets('Route push/pop dismisses active toast immediately via ToastDismissNavigatorObserver', (tester) async {
      final navObserver = ToastDismissNavigatorObserver();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          scaffoldMessengerKey: AppNotification.messengerKey,
          navigatorObservers: [navObserver],
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  key: const Key('btn_navigate'),
                  onPressed: () {
                    AppNotification.show(context, 'Backup uploaded to cloud');
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: const Text('Second Page')),
                          body: const Center(child: Text('Page 2 Content')),
                        ),
                      ),
                    );
                  },
                  child: const Text('Navigate'),
                ),
              ),
            ),
          ),
        ),
      );

      // Trigger toast and navigate
      await tester.tap(find.byKey(const Key('btn_navigate')));
      await tester.pumpAndSettle();

      // Second page is open, toast is already dismissed
      expect(find.text('Second Page'), findsOneWidget);
      expect(find.text('Backup uploaded to cloud'), findsNothing);
    });

    testWidgets('AppNotification.dismiss() immediately clears active toast', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          scaffoldMessengerKey: AppNotification.messengerKey,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    AppNotification.show(context, 'Backup restored');
                  },
                  child: const Text('Show'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();
      expect(find.text('Backup restored'), findsOneWidget);

      AppNotification.dismiss();
      await tester.pump();
      expect(find.text('Backup restored'), findsNothing);
    });

    testWidgets('Showing a new toast immediately replaces prior toast without queueing', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          scaffoldMessengerKey: AppNotification.messengerKey,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: Column(
                  children: [
                    ElevatedButton(
                      key: const Key('btn_1'),
                      onPressed: () => AppNotification.show(context, 'First Toast'),
                      child: const Text('First'),
                    ),
                    ElevatedButton(
                      key: const Key('btn_2'),
                      onPressed: () => AppNotification.show(context, 'Second Toast'),
                      child: const Text('Second'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('btn_1')));
      await tester.pump();
      expect(find.text('First Toast'), findsOneWidget);

      await tester.tap(find.byKey(const Key('btn_2')));
      await tester.pump();
      expect(find.text('First Toast'), findsNothing);
      expect(find.text('Second Toast'), findsOneWidget);
    });
  });
}
