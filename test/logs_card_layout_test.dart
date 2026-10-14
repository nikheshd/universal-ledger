import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:universal_ledger/database/database.dart';
import 'package:universal_ledger/screens/logs/log_card.dart';
import 'package:universal_ledger/theme/app_theme.dart';

void main() {
  Widget buildTestCard({
    required Log log,
    required Template template,
    required double screenWidth,
  }) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: screenWidth,
            child: LogCard.fromLog(
              log: log,
              template: template,
              formattedTime: '10:45 PM',
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('LogCard does not overflow across compact, standard, and large screens', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Finances',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Expense',
      unit1Label: 'rs',
      displayFormat: '[Expense] [rs]',
      colorSeed: 0xFF4CAF50,
      isPinnedToDashboard: false,
    );

    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 120.5,
      name: 'Super Long Dining Log Name That Could Exceed Space',
    );

    FlutterErrorDetails? caughtDetails;
    final oldHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      caughtDetails = details;
    };
    addTearDown(() => FlutterError.onError = oldHandler);

    for (final width in [280.0, 320.0, 360.0, 390.0, 412.0, 600.0]) {
      caughtDetails = null;
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildTestCard(log: log, template: template, screenWidth: width));
      await tester.pumpAndSettle();

      final err = tester.takeException();
      if (caughtDetails != null) {
        // ignore: avoid_print
        print('FULL ERROR DETAILS FOR WIDTH $width:\n${caughtDetails!.toString()}');
      }
      expect(err, isNull, reason: 'Overflow occurred at screen width $width');
    }
  });

  testWidgets('Compact card displays only log name when present, and category name when absent', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Finances',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Expense',
      unit1Label: 'rs',
      displayFormat: '[Expense] [rs]',
      colorSeed: 0xFF4CAF50,
      isPinnedToDashboard: false,
    );

    final logWithName = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 20.0,
      name: 'Dining',
    );

    await tester.pumpWidget(buildTestCard(log: logWithName, template: template, screenWidth: 400));
    await tester.pumpAndSettle();

    // Log name 'Dining' should be shown
    expect(find.text('Dining'), findsOneWidget);
    // 'Finances' should NOT be shown in the card when log name is present
    expect(find.text('Finances'), findsNothing);

    final logWithoutName = Log(
      id: 'l2',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 20.0,
      name: null,
    );

    await tester.pumpWidget(buildTestCard(log: logWithoutName, template: template, screenWidth: 400));
    await tester.pumpAndSettle();

    // Category 'Finances' should be shown as title when log name is absent
    expect(find.text('Finances'), findsOneWidget);
  });

  testWidgets('When log value is short, badge is compact and does not stretch across card', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Finances',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Expense',
      unit1Label: 'rs',
      displayFormat: '[Expense] [rs]',
      colorSeed: 0xFF4CAF50,
      isPinnedToDashboard: false,
    );

    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 20.0,
      name: 'Dining',
    );

    await tester.pumpWidget(buildTestCard(log: log, template: template, screenWidth: 500));
    await tester.pumpAndSettle();

    // Find the badge Container containing the value '20 rs'
    final badgeFinder = find.ancestor(
      of: find.text('20 rs'),
      matching: find.byType(Container),
    );
    expect(badgeFinder, findsWidgets);

    final badgeRenderBox = tester.renderObject(badgeFinder.first) as RenderBox;
    // Badge width should be compact (well under 150px on a 500px screen)
    expect(badgeRenderBox.size.width < 120.0, isTrue,
        reason: 'Badge should be compact, actual: ${badgeRenderBox.size.width}');
  });

  testWidgets('Date/time is always aligned to the right', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Finances',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Expense',
      unit1Label: 'rs',
      displayFormat: '[Expense] [rs]',
      colorSeed: 0xFF4CAF50,
      isPinnedToDashboard: false,
    );

    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 20.0,
      name: 'Dining',
    );

    const screenWidth = 400.0;
    await tester.pumpWidget(buildTestCard(log: log, template: template, screenWidth: screenWidth));
    await tester.pumpAndSettle();

    final timeFinder = find.text('10:45 PM');
    expect(timeFinder, findsOneWidget);

    final timeRenderBox = tester.renderObject(timeFinder) as RenderBox;
    final timePosition = timeRenderBox.localToGlobal(Offset.zero);

    // The time should be positioned near the right edge of the card
    // Right padding of card is 10px, so time right edge should be very close to screen width (e.g. > 320)
    final timeRightEdge = timePosition.dx + timeRenderBox.size.width;
    expect(timeRightEdge > 340.0, isTrue,
        reason: 'Time right edge should be near right edge of 400px screen, actual: $timeRightEdge');
  });

  testWidgets('Log name disables auto crawl but supports manual scroll when it is too big', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Finances',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Expense',
      unit1Label: 'rs',
      displayFormat: '[Expense] [rs]',
      colorSeed: 0xFF4CAF50,
      isPinnedToDashboard: false,
    );

    const veryLongName = 'Very Extravagant Fine Dining At The Luxury Palace Hotel With Colleagues';
    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 20.0,
      name: veryLongName,
    );

    // Render with 320px width where the long name definitely overflows its allocated share
    await tester.pumpWidget(buildTestCard(log: log, template: template, screenWidth: 320));
    await tester.pumpAndSettle();

    // Verify CrawlerText is used for the very long log name
    final crawlerFinder = find.ancestor(
      of: find.text(veryLongName),
      matching: find.byType(CrawlerText),
    );
    expect(crawlerFinder, findsOneWidget);

    final titleCrawler = tester.widget<CrawlerText>(crawlerFinder);
    expect(titleCrawler.autoCrawl, isFalse, reason: 'Log title must have autoCrawl disabled');

    // Value badge should still have autoCrawl enabled
    final badgeCrawlerFinder = find.ancestor(
      of: find.text('20 rs'),
      matching: find.byType(CrawlerText),
    );
    expect(badgeCrawlerFinder, findsOneWidget);
    final badgeCrawler = tester.widget<CrawlerText>(badgeCrawlerFinder);
    expect(badgeCrawler.autoCrawl, isTrue, reason: 'Value badge must retain autoCrawl enabled');

    // Title should render a SingleChildScrollView for manual swipe/scroll
    final scrollFinder = find.descendant(
      of: crawlerFinder,
      matching: find.byType(SingleChildScrollView),
    );
    expect(scrollFinder, findsOneWidget);

    // Title scroll offset should remain 0 over time (no auto crawling)
    final scrollable = tester.widget<SingleChildScrollView>(scrollFinder);
    final controller = scrollable.controller!;
    expect(controller.position.pixels, equals(0.0));

    await tester.pump(const Duration(seconds: 2));
    expect(controller.position.pixels, equals(0.0), reason: 'Title should not auto-crawl over time');

    // User can manually scroll the title
    await tester.drag(scrollFinder, const Offset(-50, 0));
    await tester.pumpAndSettle();
    expect(controller.position.pixels, greaterThan(0.0), reason: 'User should be able to manually scroll title');
  });

  testWidgets('Value display begins at a uniform horizontal position across different cards regardless of title length', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Finances',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Expense',
      unit1Label: 'rs',
      displayFormat: '[Expense] [rs]',
      colorSeed: 0xFF4CAF50,
      isPinnedToDashboard: false,
    );

    final log1 = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 10.0,
      name: 'Tea',
    );

    final log2 = Log(
      id: 'l2',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 20.0,
      name: 'Dining',
    );

    final log3 = Log(
      id: 'l3',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 30.0,
      name: 'Very Long Dining Log Name At An Expensive Restaurant In The City',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: Column(
              children: [
                LogCard.fromLog(log: log1, template: template, formattedTime: '10:00 AM'),
                LogCard.fromLog(log: log2, template: template, formattedTime: '10:15 AM'),
                LogCard.fromLog(log: log3, template: template, formattedTime: '10:30 AM'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final badge1 = tester.renderObject(find.ancestor(of: find.text('10 rs'), matching: find.byType(Container)).first) as RenderBox;
    final badge2 = tester.renderObject(find.ancestor(of: find.text('20 rs'), matching: find.byType(Container)).first) as RenderBox;
    final badge3 = tester.renderObject(find.ancestor(of: find.text('30 rs'), matching: find.byType(Container)).first) as RenderBox;

    final x1 = badge1.localToGlobal(Offset.zero).dx;
    final x2 = badge2.localToGlobal(Offset.zero).dx;
    final x3 = badge3.localToGlobal(Offset.zero).dx;

    expect(x1, equals(x2));
    expect(x2, equals(x3));
  });
}
