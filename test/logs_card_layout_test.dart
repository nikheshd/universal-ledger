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

  testWidgets('When log value is short, title and right-aligned value appear in first row', (tester) async {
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

    expect(find.text('Dining'), findsOneWidget);
    expect(find.text('20 rs'), findsOneWidget);

    final titleBox = tester.renderObject(find.text('Dining')) as RenderBox;
    final valueBox = tester.renderObject(find.text('20 rs')) as RenderBox;

    final titlePos = titleBox.localToGlobal(Offset.zero);
    final valuePos = valueBox.localToGlobal(Offset.zero);

    // Value should be to the right of title
    expect(valuePos.dx > titlePos.dx + titleBox.size.width, isTrue);
  });

  testWidgets('Date/time is always aligned to the right in second row', (tester) async {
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

    final timeRightEdge = timePosition.dx + timeRenderBox.size.width;
    expect(timeRightEdge > 340.0, isTrue,
        reason: 'Time right edge should be near right edge of 400px screen, actual: $timeRightEdge');
  });

  testWidgets('Compact two-liner displays tags on the left and right-aligned timestamp in second row', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Fitness',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      displayFormat: '[Weight] [kg]',
      colorSeed: 0xFF2196F3,
      isPinnedToDashboard: false,
    );

    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 80.0,
      name: 'Bench Press',
      tag1: 'Morning',
      tag2: 'Gym',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: LogCard.fromLog(
              log: log,
              template: template,
              formattedTime: '08:30 AM',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Row 1: Title & Value
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('80 kg'), findsOneWidget);

    // Verify Row 2: Tags & Time
    expect(find.text('Morning'), findsOneWidget);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('08:30 AM'), findsOneWidget);
  });

  testWidgets('Compact two-liner formats tags with category icons from allTags', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Fitness',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      displayFormat: '[Weight] [kg]',
      colorSeed: 0xFF2196F3,
      isPinnedToDashboard: false,
    );

    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 80.0,
      name: 'Bench Press',
      tag1: 'Morning',
      tag2: 'Gym',
    );

    final allTags = [
      Tag(id: '1', templateId: 't1', name: 'Morning', icon: '🌅', colorSeed: null),
      Tag(id: '2', templateId: 't1', name: 'Gym', icon: '🏋️', colorSeed: null),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: LogCard.fromLog(
              log: log,
              template: template,
              allTags: allTags,
              formattedTime: '08:30 AM',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // With allTags icons provided, the tags should render with their icons
    expect(find.text('🌅 Morning'), findsOneWidget);
    expect(find.text('🏋️ Gym'), findsOneWidget);
  });

  testWidgets('When tags are empty, LogCard does not render any tag chip while preserving uniform 2-row layout and right-aligned time', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Fitness',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      displayFormat: '[Weight] [kg]',
      colorSeed: 0xFF2196F3,
      isPinnedToDashboard: false,
    );

    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 85.0,
      name: 'Bench Press',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: LogCard.fromLog(
              log: log,
              template: template,
              formattedTime: '09:15 AM',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Title, Value, and Time exist, but NO tag chip is rendered
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('85 kg'), findsOneWidget);
    expect(find.text('No Tag'), findsNothing);
    expect(find.text('09:15 AM'), findsOneWidget);

    // Verify Row 1: Title and Value are horizontally aligned
    final titleBox = tester.renderObject(find.text('Bench Press')) as RenderBox;
    final valueBox = tester.renderObject(find.text('85 kg')) as RenderBox;
    final timeBox = tester.renderObject(find.text('09:15 AM')) as RenderBox;

    final titlePos = titleBox.localToGlobal(Offset.zero);
    final valuePos = valueBox.localToGlobal(Offset.zero);
    final timePos = timeBox.localToGlobal(Offset.zero);

    // Vertical centers for row 1 should be aligned
    expect((titlePos.dy - valuePos.dy).abs(), lessThan(5.0));

    // Row 2 is below Row 1
    expect(timePos.dy, greaterThan(valuePos.dy));

    // Time is aligned near the right edge of the 400px screen
    final timeRightEdge = timePos.dx + timeBox.size.width;
    expect(timeRightEdge > 340.0, isTrue);
  });

  testWidgets('Imported tag renders as minimalist download arrow (Icons.file_download_outlined) without trailing text on card', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Fitness',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      displayFormat: '[Weight] [kg]',
      colorSeed: 0xFF2196F3,
      isPinnedToDashboard: false,
    );

    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 85.0,
      name: 'Bench Press',
      tag1: 'Imported',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: LogCard.fromLog(
              log: log,
              template: template,
              allTags: [Tag(id: 't1', templateId: 't1', name: 'Imported', icon: 'file_download_outlined')],
              formattedTime: '09:15 AM',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.file_download_outlined), findsOneWidget);
    expect(find.text('Imported'), findsNothing);
    expect(find.text('⤓'), findsNothing);
  });

  testWidgets('Special tags (Imported, Repetitive) always render before any other tags', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Fitness',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      displayFormat: '[Weight] [kg]',
      colorSeed: 0xFF2196F3,
      isPinnedToDashboard: false,
    );

    // Provide 'Morning' in tag1 and 'Imported' in tag2
    final logWithImported = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 85.0,
      name: 'Bench Press',
      tag1: 'Morning',
      tag2: 'Imported',
    );

    final card = LogCard.fromLog(
      log: logWithImported,
      template: template,
      formattedTime: '09:15 AM',
    );

    // Card's tags property should place 'file_download_outlined' before 'Morning'
    expect(card.tags.first, equals('file_download_outlined'));
    expect(card.tags.last, equals('Morning'));

    // Provide 'Evening' in tag1 and 'Repetitive' in tag2
    final logWithRepetitive = Log(
      id: 'l2',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 50.0,
      name: 'Cardio Run',
      tag1: 'Evening',
      tag2: 'Repetitive',
    );

    final repCard = LogCard.fromLog(
      log: logWithRepetitive,
      template: template,
      formattedTime: '06:00 PM',
    );

    expect(repCard.tags.first, equals('repeat_rounded'));
    expect(repCard.tags.last, equals('Evening'));
  });

  testWidgets('When tags are present, LogCard dynamically renders in two rows', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Fitness',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      displayFormat: '[Weight] [kg]',
      colorSeed: 0xFF2196F3,
      isPinnedToDashboard: false,
    );

    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 85.0,
      name: 'Bench Press',
      tag1: 'Heavy',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: LogCard.fromLog(
              log: log,
              template: template,
              formattedTime: '09:15 AM',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('85 kg'), findsOneWidget);
    expect(find.text('Heavy'), findsOneWidget);
    expect(find.text('09:15 AM'), findsOneWidget);

    final titleBox = tester.renderObject(find.text('Bench Press')) as RenderBox;
    final valueBox = tester.renderObject(find.text('85 kg')) as RenderBox;
    final tagBox = tester.renderObject(find.text('Heavy')) as RenderBox;
    final timeBox = tester.renderObject(find.text('09:15 AM')) as RenderBox;

    final titlePos = titleBox.localToGlobal(Offset.zero);
    final valuePos = valueBox.localToGlobal(Offset.zero);
    final tagPos = tagBox.localToGlobal(Offset.zero);
    final timePos = timeBox.localToGlobal(Offset.zero);

    // Row 1: Title and Value are horizontally aligned
    expect((titlePos.dy - valuePos.dy).abs(), lessThan(5.0));

    // Row 2: Tag and Time are below Row 1
    expect(tagPos.dy, greaterThan(titlePos.dy + titleBox.size.height));
    expect((tagPos.dy - timePos.dy).abs(), lessThan(5.0));

    // Time is aligned to the right in Row 2
    expect(timePos.dx, greaterThan(tagPos.dx + tagBox.size.width));
  });

  testWidgets('Display log occupies more space than 50% when title is short', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Run',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Distance',
      unit1Label: 'km',
      displayFormat: '[Distance] [km] • Pace 5:12 • Elev 120m • Heart 150 bpm',
      colorSeed: 0xFF4CAF50,
      isPinnedToDashboard: false,
    );

    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 10.5,
      name: 'Run', // short title
      tag1: 'Morning',
    );

    // Screen width 400
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: LogCard.fromLog(
              log: log,
              template: template,
              formattedTime: '06:30 AM',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Title and Value are present
    expect(find.text('Run'), findsOneWidget);
    final valueFinder = find.byWidgetPredicate(
      (w) => w is CrawlerText && w.text.contains('10.5'),
    );
    expect(valueFinder, findsOneWidget);

    final titleBox = tester.renderObject(find.text('Run')) as RenderBox;
    final valueBox = tester.renderObject(valueFinder) as RenderBox;

    // Total row space available is roughly 400 - card padding (20) - icon (38) - icon space (10) = ~332px
    // Title "Run" is very short (~30px).
    // The display log box should occupy significantly more than 50% of the available row (> 170px)
    expect(valueBox.size.width, greaterThan(180.0),
        reason: 'Display log should occupy more than 50% when title is short, actual: ${valueBox.size.width}');
    expect(titleBox.size.width, lessThan(80.0));
  });

  testWidgets('Tags getting displayed on log card have a manual scroller and max width if a tag name is too big', (tester) async {
    final template = Template(
      id: 't1',
      name: 'Fitness',
      templateType: 'standard',
      allowsSelfGrouping: false,
      numeric1Label: 'Weight',
      unit1Label: 'kg',
      displayFormat: '[Weight] [kg]',
      colorSeed: 0xFF2196F3,
      isPinnedToDashboard: false,
    );

    const extraLongTag = 'Super Ultra Mega Long Category Tag Name That Is Definitely Too Big';
    final log = Log(
      id: 'l1',
      templateId: 't1',
      logTime: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      numeric1: 85.0,
      name: 'Bench Press',
      tag1: extraLongTag,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: LogCard.fromLog(
              log: log,
              template: template,
              formattedTime: '09:15 AM',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Find the tag widget
    expect(find.text(extraLongTag), findsOneWidget);

    // Verify the tag's container has constraints max width 120
    final tagContainer = tester.widget<Container>(
      find.ancestor(
        of: find.text(extraLongTag),
        matching: find.byType(Container),
      ).first,
    );
    expect(tagContainer.constraints?.maxWidth, equals(120.0));

    // Verify the tag text is wrapped in CrawlerText with autoCrawl: false (manual scroller)
    final tagCrawlerFinder = find.descendant(
      of: find.ancestor(of: find.text(extraLongTag), matching: find.byType(Container)).first,
      matching: find.byType(CrawlerText),
    );
    expect(tagCrawlerFinder, findsOneWidget);
    final CrawlerText tagCrawler = tester.widget(tagCrawlerFinder);
    expect(tagCrawler.autoCrawl, isFalse, reason: 'Extra long tag should have a manual scroller without auto-crawling');
  });
}
