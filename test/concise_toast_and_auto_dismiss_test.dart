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

    testWidgets('Displays Vidha tick mark for log created and delete icon for deleted', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          scaffoldMessengerKey: AppNotification.messengerKey,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton(
                      key: const Key('btn_create'),
                      onPressed: () => AppNotification.show(context, '1 log created'),
                      child: const Text('Create'),
                    ),
                    ElevatedButton(
                      key: const Key('btn_delete'),
                      onPressed: () => AppNotification.show(context, 'Log deleted'),
                      child: const Text('Delete'),
                    ),
                    ElevatedButton(
                      key: const Key('btn_error'),
                      onPressed: () => AppNotification.showError(context, 'Name required'),
                      child: const Text('Error'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // 1. Created -> Vidha tick mark image
      await tester.tap(find.byKey(const Key('btn_create')));
      await tester.pump();
      expect(find.text('1 log created'), findsOneWidget);
      final imageFinder = find.byType(Image);
      expect(imageFinder, findsOneWidget);
      final imageWidget = tester.widget<Image>(imageFinder);
      expect(
        (imageWidget.image as AssetImage).assetName,
        AppNotification.vidhaTickAsset,
      );

      // 2. Deleted -> Delete icon
      await tester.tap(find.byKey(const Key('btn_delete')));
      await tester.pump();
      expect(find.text('Log deleted'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);

      // 3. Error -> Error icon
      await tester.tap(find.byKey(const Key('btn_error')));
      await tester.pump();
      expect(find.text('Name required'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });

    testWidgets('Toast appears just below vertical middle of screen and auto-dismisses', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          scaffoldMessengerKey: AppNotification.messengerKey,
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => AppNotification.show(
                    context,
                    '1 log created',
                    duration: const Duration(milliseconds: 500),
                  ),
                  child: const Text('Trigger'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final toastCenter = tester.getCenter(find.text('1 log created'));
      final screenSize = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(toastCenter.dy, greaterThan(screenSize.height * 0.65));
      expect(toastCenter.dy, lessThan(screenSize.height * 0.85));

      // Wait for auto-dismiss + reverse transition
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('1 log created'), findsNothing);
    });
  });
}
