import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Represents an individual step within a help topic.
class HelpStep {
  final String title;
  final String description;
  final List<String> pointers;
  final String badge;

  const HelpStep({
    required this.title,
    required this.description,
    required this.pointers,
    required this.badge,
  });
}

/// Represents a comprehensive topic in the Help & Guides catalog.
class HelpTopic {
  final String id;
  final String title;
  final String summary;
  final IconData icon;
  final List<HelpStep> steps;
  final List<String> tips;
  final List<String> clarifications;

  const HelpTopic({
    required this.id,
    required this.title,
    required this.summary,
    required this.icon,
    required this.steps,
    required this.tips,
    required this.clarifications,
  });
}

/// Full Help & Guides screen in Settings.
///
/// Provides step-by-step instructions, pro tips, clarifications, and deep-linkable sections.
class HelpSettingsScreen extends StatefulWidget {
  final String? initialTopicId;

  const HelpSettingsScreen({
    super.key,
    this.initialTopicId,
  });

  @override
  State<HelpSettingsScreen> createState() => _HelpSettingsScreenState();
}

class _HelpSettingsScreenState extends State<HelpSettingsScreen> {
  final ScrollController _scrollController = ScrollController();
  final Set<String> _expandedTopicIds = {};
  String _selectedCategoryFilter = 'all';

  @override
  void initState() {
    super.initState();
    if (widget.initialTopicId != null) {
      _expandedTopicIds.add(widget.initialTopicId!);
      _selectedCategoryFilter = widget.initialTopicId!;
    } else {
      // Expand the first topic by default for immediate discoverability
      _expandedTopicIds.add('categories');
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<HelpTopic> _buildTopics(BuildContext context) {
    return [
      const HelpTopic(
        id: 'categories',
        title: 'Categories & Custom Fields',
        summary: 'Templates, custom numerics, tags, display layouts, and dynamic descriptions',
        icon: Icons.category_rounded,
        steps: [
          HelpStep(
            badge: 'STEP 1',
            title: 'Name, Icon & Theme Accent Color',
            description: 'Define a distinct identity for your tracking category.',
            pointers: [
              'Choose a clear name such as Expenses, Body Weight, Daily Reading, or Fuel.',
              'Select an icon and vibrant color palette that will automatically accent all category charts, cards, and goals.',
            ],
          ),
          HelpStep(
            badge: 'STEP 2',
            title: 'Define Custom Numeric & Duration Fields',
            description: 'Configure up to 10 numeric metrics or duration fields per entry.',
            pointers: [
              'Add up to 10 custom numeric columns (e.g. Amount, Reps, Liters, Calories, Duration).',
              'Mark any field as a Duration numeric to display it in h:mm format and unlock a live stopwatch timer during logging.',
              'Aggregations like SUM(Duration) automatically format into readable units (e.g. 2 days 10 hrs) on Goals, Summary, and Overview cards.',
              'Keep field names concise so they look clean inside formula expressions and metric cards.',
            ],
          ),
          HelpStep(
            badge: 'STEP 3',
            title: 'Tag Management & Badges',
            description: 'Create multi-dimensional tags for classification and goal scoping.',
            pointers: [
              'Add tags with custom icons and accent colors (e.g. Food 🍔, Transport 🚗).',
              'Tags enable precision filtering in the Logs tab and targeted goal evaluations.',
            ],
          ),
          HelpStep(
            badge: 'STEP 4',
            title: 'Log Display Format & Cards',
            description: 'Craft custom visual layouts for your category log cards.',
            pointers: [
              'Use interactive tokens to arrange fields: [Amount] • [Note].',
              'Tap the + button to insert custom separators, symbols, or text.',
              'Logs throughout the app immediately adopt your customized card structure.',
            ],
          ),
          HelpStep(
            badge: 'STEP 5',
            title: 'Dynamic Description Builder',
            description: 'Write expressions to auto-generate meaningful subtitles.',
            pointers: [
              'Combine text and numeric fields to generate dynamic subtitles like "Spent \$Amount on Tag".',
            ],
          ),
        ],
        tips: [
          'Keep numeric field names short and descriptive so they fit neatly in formula chips.',
          'Tap the dotted "+ Add Category" box at the end of the Categories tab anytime to add a starter or custom category.',
          'Use Import Logs (AI Prompt & Paste Data) on any category to convert unstructured text or notes into structured logs.',
          'Reordering categories updates their priority order across the Home filter bar and pickers.',
        ],
        clarifications: [
          'Editing a category name or icon automatically updates all existing logs, goals, and automations linked to it.',
        ],
      ),
      const HelpTopic(
        id: 'logs',
        title: 'Logs & Everyday Tracking',
        summary: 'Quick entry, repetitive schedules, smart filters, multi-select, and audit trails',
        icon: Icons.receipt_long_rounded,
        steps: [
          HelpStep(
            badge: 'STEP 1',
            title: 'Universal Quick Logging & Duration Timer',
            description: 'Record an entry anywhere in the app with minimal taps or a live stopwatch.',
            pointers: [
              'Tap the top-right + button, Quick Actions on Home, or any dotted "+ Add" card.',
              'Fill in numeric values with the built-in calculator keypad, select tags, and attach optional notes.',
              'For Duration fields, open the full-screen stopwatch timer to Start, Pause, Reset, or Resume.',
              'If the full-screen timer is running when you tap Apply & Save, the log timestamp automatically updates to that moment; manual inline edits keep your chosen timestamp.',
            ],
          ),
          HelpStep(
            badge: 'STEP 2',
            title: 'Repetitive & Scheduled Logs',
            description: 'Automate tracking for consistent daily or weekly habits.',
            pointers: [
              'Configure recurring intervals: Daily, Alternate Days, Selected Days of Week, or Monthly.',
              'Upcoming recurring entries appear ready to log without re-typing details.',
            ],
          ),
          HelpStep(
            badge: 'STEP 3',
            title: 'Smart Filtering & Default Views',
            description: 'Search and inspect entries with multi-dimensional criteria.',
            pointers: [
              'The Logs tab opens with a default Last 30 Days window and concise summary mode.',
              'Filter by date range, specific category, included/excluded tags, or concise mode.',
              'Tapping the bottom navigation "Logs" tab icon resets your filter back to Last 30 Days defaults.',
              'Drill-down navigations (from activity heatmaps, dashboards, or goals) preserve your targeted filters.',
            ],
          ),
          HelpStep(
            badge: 'STEP 4',
            title: 'Multi-Select & Batch Actions',
            description: 'Manage multiple logs simultaneously without entering menus.',
            pointers: [
              'Long press any log card to immediately activate multi-selection.',
              'Tap additional cards to select them with checkmarks.',
              'Tap the Trash icon to batch-delete selected logs in one operation.',
            ],
          ),
          HelpStep(
            badge: 'STEP 5',
            title: 'Audit Trail & Trash Recovery',
            description: 'Inspect created/modified timestamps or recover soft-deleted logs.',
            pointers: [
              'Deleted logs are safely soft-deleted to prevent accidental data loss.',
              'Visit Settings > Log History to view full audit timestamps or permanently purge trash.',
            ],
          ),
        ],
        tips: [
          'Long press on any log card to quickly select multiple items without needing a top-bar button.',
          'Toggle "Concise" in the filter sheet for a streamlined high-density list view.',
        ],
        clarifications: [
          'Logs are stored locally on your device with millisecond-accurate timestamps.',
        ],
      ),
      const HelpTopic(
        id: 'goals',
        title: 'Goals, Metrics & Target Conditions',
        summary: 'Formulas, multi-metric conditions (≥, ≤, Between), display patterns, and tag filters',
        icon: Icons.track_changes_rounded,
        steps: [
          HelpStep(
            badge: 'STEP 1',
            title: 'Choose Period & Cadence',
            description: 'Establish the timeframe for evaluating progress.',
            pointers: [
              'Select Recurring (Daily, Weekly, Monthly, Yearly) for habits and recurring budgets.',
              'Select Milestone for one-time achievements and long-term targets.',
              'Pick the associated category that provides the raw logs for calculation.',
            ],
          ),
          HelpStep(
            badge: 'STEP 2',
            title: 'Define Metrics & Formula Rules',
            description: 'Build mathematical evaluation rules against logged numbers.',
            pointers: [
              'Choose an aggregation function: SUM, AVG, COUNT, MIN, or MAX.',
              'Set target bounds: Enable Minimum (≥), Maximum (≤), or enable both to require values between a range.',
              'Tap directly on any metric card in the goal editor to modify its parameters.',
            ],
          ),
          HelpStep(
            badge: 'STEP 3',
            title: 'Card-Based Metric Display Format',
            description: 'Structure how the metric progress is rendered across cards.',
            pointers: [
              'Arrange interactive cards: [Metric], [Target Low], [Target High].',
              'Vidha automatically defaults to clean formats (e.g. Metric / Target or Metric / Min - Max).',
            ],
          ),
          HelpStep(
            badge: 'STEP 4',
            title: 'Tag Filtering: All, Include, or Exclude',
            description: 'Control exactly which logs count toward the goal.',
            pointers: [
              'All: Every log in the category contributes.',
              'Include: Only logs with checked (✓) tags are calculated.',
              'Exclude: Logs with crossed (✕) tags are ignored (e.g. exclude cheat meals from diet goals).',
            ],
          ),
          HelpStep(
            badge: 'STEP 5',
            title: 'Target Versions & Period History',
            description: 'Track how your goals evolve over time without rewriting past history.',
            pointers: [
              'Create new target versions when your lifestyle or habits change.',
              'Past evaluation periods preserve their original targets and historical met/missed status.',
              'Tap "Show logs" in any historical period to inspect the exact logs that contributed.',
            ],
          ),
        ],
        tips: [
          'Add active goals directly to your Home tab for instant daily motivation and tracking.',
          'For Between targets, percentage progress is calculated against the minimum threshold.',
        ],
        clarifications: [
          'Goals recalculate in real-time instantly as logs are added, updated, or deleted.',
        ],
      ),
      const HelpTopic(
        id: 'automations',
        title: 'Smart Automations',
        summary: 'Inter-category linking, auto-generating child logs, and variable formula mapping',
        icon: Icons.bolt_rounded,
        steps: [
          HelpStep(
            badge: 'STEP 1',
            title: 'Select Trigger & Target Categories',
            description: 'Connect two distinct tracking categories.',
            pointers: [
              'Choose a source category as the trigger (e.g. Workouts).',
              'Choose a target category where a linked entry should be created (e.g. Water or Hydration).',
            ],
          ),
          HelpStep(
            badge: 'STEP 2',
            title: 'Map Fields with Formula Expressions',
            description: 'Compute target numeric values dynamically.',
            pointers: [
              'Reference source variables (e.g. Amount * 0.75 or Minutes * 12).',
              'Pass tags or custom notes into the automatically created child log.',
            ],
          ),
          HelpStep(
            badge: 'STEP 3',
            title: 'Toggle & Manage Active Rules',
            description: 'Control your active automation pipelines in Settings > Automations.',
            pointers: [
              'Enable or disable rules at any time with a single switch.',
              'Automations run entirely offline inside SQLite transactions.',
            ],
          ),
        ],
        tips: [
          'Automations keep related trackers synced without duplicate data entry.',
        ],
        clarifications: [
          'Deleting an automation rule does not delete past logs created by it.',
        ],
      ),
      const HelpTopic(
        id: 'home',
        title: 'Home Hub & Dashboards',
        summary: 'Auto-hiding bars, category filter chips, edit mode, custom dashboards, and pinning',
        icon: Icons.dashboard_rounded,
        steps: [
          HelpStep(
            badge: 'STEP 1',
            title: 'Navigate Category Hubs & Auto-Hiding Bars',
            description: 'Maximize card space while browsing your daily hub.',
            pointers: [
              'Swipe or tap the category pills at the top of the Home tab, or choose "ALL" for a unified overview.',
              'Scrolling down on the Home tab smoothly hides both the top header and bottom navigation bar so more cards fit on screen.',
              'Scrolling up even slightly brings both bars right back.',
            ],
          ),
          HelpStep(
            badge: 'STEP 2',
            title: 'Enter Edit Mode & Dotted Add Card',
            description: 'Customize the layout, sizes, and organization of your cards.',
            pointers: [
              'Long-press any card (or tap Edit Home) to enter rearrangement mode, drag to reorder, resize heights, or add spacing.',
              'Scroll to the bottom of Home and tap the dotted "+ Add Card" box to add built-in modules or pinned dashboards anytime.',
              'Pressing the system back button while in Edit Mode safely exits without quitting the app.',
            ],
          ),
          HelpStep(
            badge: 'STEP 3',
            title: 'Custom & Goal Dashboards',
            description: 'Pin visual dashboards (not individual goals) directly onto Home.',
            pointers: [
              'Create Custom Dashboards (Composition, Upcoming, Summary, or History) in Settings > Dashboards or from a Category.',
              'Pin any Goal Dashboard or Custom Dashboard to Home using its pin toggle or the "+ Add Card" sheet.',
              'Unsaved changes when creating or editing a Custom Dashboard are protected by a discard confirmation dialog.',
            ],
          ),
          HelpStep(
            badge: 'STEP 4',
            title: 'Instant Home Reset',
            description: 'Quickly return to a clean baseline view.',
            pointers: [
              'Tapping the "Home" icon in the bottom navigation bar resets to "ALL", shows the top/bottom bars, and scrolls to the top.',
            ],
          ),
        ],
        tips: [
          'Use spacer cards in edit mode to group related trackers visually.',
          'Swipe horizontally on Summary, Composition, or Goal Dashboard cards to switch between primary and historic views.',
        ],
        clarifications: [
          'Pins live on Dashboards rather than Goals—so each goal can stay focused while you pin only the exact chart cards you want on Home.',
        ],
      ),
      const HelpTopic(
        id: 'storage',
        title: 'Data, Privacy & Cloud Backup',
        summary: 'Offline SQLite database, pre-restore safety snapshots, and Google Drive backup',
        icon: Icons.storage_rounded,
        steps: [
          HelpStep(
            badge: 'STEP 1',
            title: 'Offline-First SQLite Architecture',
            description: 'Complete data ownership and privacy.',
            pointers: [
              'All your logs, templates, goals, and automations live 100% on your device in SQLite.',
              'Vidha never requires accounts or external servers to operate.',
            ],
          ),
          HelpStep(
            badge: 'STEP 2',
            title: 'Automated Local Snapshots',
            description: 'Periodic backups stored safely on device storage.',
            pointers: [
              'Vidha automatically creates local backups on a scheduled frequency.',
              'Export database snapshots anytime from Settings > Data & Storage.',
            ],
          ),
          HelpStep(
            badge: 'STEP 3',
            title: 'Pre-Restore Safety Shield',
            description: 'Automatic fail-safe protection before any restore.',
            pointers: [
              'Whenever a database restore is initiated, Vidha first creates a pre-restore backup.',
              'If you accidentally restore an older backup, your latest data is never lost.',
            ],
          ),
          HelpStep(
            badge: 'STEP 4',
            title: 'Google Drive Cloud Sync & Auto-Backup',
            description: 'Direct device-to-Google backups via Google Sign-In.',
            pointers: [
              'Sign in with Google in Settings > Cloud & Account.',
              'Choose an auto-backup schedule—Every 3 hours, Every 6 hours, Every 12 hours, Daily, or Weekly.',
              'Vidha exports a clean snapshot of your local SQLite ledger and preferences directly from your device to Google Drive\'s hidden appDataFolder over HTTPS.',
              'Backups stay isolated from your regular Drive files and never pass through or become accessible to the developer.',
            ],
          ),
          HelpStep(
            badge: 'STEP 5',
            title: 'Local Reminders & Notifications',
            description: 'Stay consistent with on-device End-of-Day and Due Logs alerts.',
            pointers: [
              'Grant notification permission during onboarding/sign-in or anytime in Settings > Notifications.',
              'Configure End-of-Day reminders and Due Logs reminder times, and review past alerts in Notification History.',
            ],
          ),
        ],
        tips: [
          'Export a manual backup file before switching phones or major OS upgrades.',
        ],
        clarifications: [
          'Google Sign-In tokens and Drive backups communicate strictly between your device and your own Google account, so the developer cannot view, intercept, or access your backups.',
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();

    final allTopics = _buildTopics(context);

    // Apply category filter
    final filteredTopics = _selectedCategoryFilter == 'all'
        ? allTopics
        : allTopics.where((t) => t.id == _selectedCategoryFilter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help & Guides'),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        controller: _scrollController,
        padding: EdgeInsets.symmetric(
          horizontal: styles.spacingMedium,
          vertical: styles.spacingSmall,
        ),
        children: [
          // Topic Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip(context, 'All Guides', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip(context, 'Categories', 'categories'),
                const SizedBox(width: 8),
                _buildFilterChip(context, 'Logs', 'logs'),
                const SizedBox(width: 8),
                _buildFilterChip(context, 'Goals', 'goals'),
                const SizedBox(width: 8),
                _buildFilterChip(context, 'Automations', 'automations'),
                const SizedBox(width: 8),
                _buildFilterChip(context, 'Home Hub', 'home'),
                const SizedBox(width: 8),
                _buildFilterChip(context, 'Data & Backup', 'storage'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          ...filteredTopics.map((topic) {
            final isExpanded = _expandedTopicIds.contains(topic.id);
            return _buildTopicCard(context, topic, isExpanded: isExpanded);
          }),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildFilterChip(BuildContext context, String label, String filterId) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = _selectedCategoryFilter == filterId;

    return FilterChip(
      selected: isSelected,
      label: Text(label),
      showCheckmark: false,
      selectedColor: colorScheme.primaryContainer,
      labelStyle: TextStyle(
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected
            ? colorScheme.onPrimaryContainer
            : colorScheme.onSurfaceVariant,
      ),
      side: BorderSide(
        color: isSelected
            ? colorScheme.primary
            : colorScheme.outlineVariant.withValues(alpha: 0.5),
      ),
      onSelected: (_) {
        setState(() {
          _selectedCategoryFilter = filterId;
        });
      },
    );
  }

  Widget _buildTopicCard(
    BuildContext context,
    HelpTopic topic, {
    required bool isExpanded,
  }) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(styles.radiusMedium),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Topic Header (Tap to Expand / Collapse)
          InkWell(
            borderRadius: BorderRadius.circular(styles.radiusMedium),
            onTap: () {
              setState(() {
                if (isExpanded) {
                  _expandedTopicIds.remove(topic.id);
                } else {
                  _expandedTopicIds.add(topic.id);
                }
              });
            },
            child: Padding(
              padding: EdgeInsets.all(styles.spacingMedium),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(styles.radiusSmall),
                    ),
                    child: Icon(
                      topic.icon,
                      color: colorScheme.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          topic.title,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          topic.summary,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),

          // Expanded Content
          if (isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.all(styles.spacingMedium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Step-by-Step Instructions
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Icon(
                          Icons.format_list_numbered_rounded,
                          size: 16,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Step-by-Step Guide',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    margin: const EdgeInsets.only(left: 10),
                    padding: const EdgeInsets.only(left: 12),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: colorScheme.primary.withValues(alpha: 0.25),
                          width: 2,
                        ),
                      ),
                    ),
                    child: Column(
                      children: topic.steps
                          .map((step) => _buildStepItem(context, step))
                          .toList(),
                    ),
                  ),

                  // Pro Tips Section (💡)
                  if (topic.tips.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _buildTipsContainer(context, topic.tips),
                  ],

                  // Clarifications Section (ℹ️)
                  if (topic.clarifications.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildClarificationsContainer(context, topic.clarifications),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStepItem(BuildContext context, HelpStep step) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(styles.radiusSmall),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  step.badge,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  step.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            step.description,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            margin: const EdgeInsets.only(left: 6),
            padding: const EdgeInsets.only(left: 10),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                  width: 1.5,
                ),
              ),
            ),
            child: Column(
              children: step.pointers
                  .map(
                    (p) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '• ',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              p,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurface,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipsContainer(BuildContext context, List<String> tips) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(styles.radiusSmall),
        border: Border.all(
          color: colorScheme.secondary.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: colorScheme.secondary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lightbulb_outline_rounded,
              size: 16,
              color: colorScheme.secondary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: tips
                  .map(
                    (tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        tip,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                          height: 1.35,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClarificationsContainer(
    BuildContext context,
    List<String> clarifications,
  ) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.tertiaryContainer.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(styles.radiusSmall),
        border: Border.all(
          color: colorScheme.tertiary.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: colorScheme.tertiary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: colorScheme.tertiary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: clarifications
                  .map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        c,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                          height: 1.35,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}
