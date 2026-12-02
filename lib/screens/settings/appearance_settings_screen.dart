import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/preferences/preferences_bloc.dart';
import '../../models/app_preferences.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_haptics.dart';
import '../../widgets/info_tooltip_icon.dart';
import '../main_navigation_screen.dart';

/// Full page dedicated to visual customization, Material You theming,
/// custom accent palettes, start of day / week preferences, and horizontal auto-scrolling.
class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();

    return BlocBuilder<PreferencesBloc, PreferencesState>(
      builder: (context, state) {
        final bloc = context.read<PreferencesBloc>();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Customization'),
            centerTitle: false,
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              styles.spacingMedium,
              styles.spacingSmall,
              styles.spacingMedium,
              styles.spacingLarge * 2 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              // 1. Theme Mode Card
              _buildThemeModeCard(context, state, bloc),
              SizedBox(height: styles.spacingMedium),

              // 2. Palette & Accents Card
              _buildPaletteCard(context, state, bloc),
              SizedBox(height: styles.spacingMedium),

              // 3. Schedule & Calendar Bounds Card (Single Compact Card)
              _buildScheduleBoundsCard(context, state, bloc),
              SizedBox(height: styles.spacingMedium),

              // 4. Number Formatting Card (Single Compact Row)
              _buildNumberFormattingCard(context, state, bloc),
              SizedBox(height: styles.spacingMedium),

              // 5. Streak & Heat Customization Card
              _buildStreakCard(context, state, bloc),
              SizedBox(height: styles.spacingMedium),

              // 6. Scrolling & Interaction Card
              _buildScrollingCard(context, state, bloc),
              SizedBox(height: styles.spacingMedium),

              // 7. Home Layout Card
              _buildHomeLayoutCard(context),
              SizedBox(height: styles.spacingLarge),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHomeLayoutCard(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('customize_home_layout_button'),
        onTap: () {
          AppHaptics.tap();
          Navigator.of(context).popUntil((route) => route.isFirst);
          MainNavigationScreen.openHomeEditMode();
        },
        child: Padding(
          padding: EdgeInsets.all(styles.spacingMedium),
          child: Row(
            children: [
              Icon(Icons.dashboard_customize_outlined, color: colorScheme.primary, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Customize Home Layout',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const InfoTooltipIcon(
                      message:
                          'Reorder, show/hide, or resize cards on the Home tab. You can also long-press any Home card to enter edit mode.',
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeModeCard(
    BuildContext context,
    PreferencesState state,
    PreferencesBloc bloc,
  ) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.brightness_6_rounded, color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Theme Mode',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<ThemeMode>(
              key: const Key('theme_mode_segmented_button'),
              segments: const [
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined, size: 18),
                  label: Text('Dark'),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined, size: 18),
                  label: Text('Light'),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.system,
                  icon: Icon(Icons.settings_suggest_outlined, size: 18),
                  label: Text('System'),
                ),
              ],
              selected: {state.themeMode},
              onSelectionChanged: (Set<ThemeMode> newSelection) {
                if (newSelection.isNotEmpty) {
                  AppHaptics.selection();
                  bloc.add(UpdateThemeModeRequested(newSelection.first));
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaletteCard(
    BuildContext context,
    PreferencesState state,
    PreferencesBloc bloc,
  ) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.palette_outlined, color: colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Color Palette',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Material You Dynamic Color Toggle
            Material(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(styles.radiusSmall),
                side: BorderSide(
                  color: state.useMaterialYou
                      ? colorScheme.primary.withValues(alpha: 0.5)
                      : colorScheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: SwitchListTile(
                key: const Key('material_you_switch_tile'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                title: Text(
                  'Dynamic Color (Material You)',
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                value: state.useMaterialYou,
                onChanged: (bool value) {
                  AppHaptics.selection();
                  bloc.add(UpdateUseMaterialYouRequested(value));
                },
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Custom Color Presets',
              style: textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),

            // Presets evenly spread across the row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: AccentPreset.values.map((preset) {
                final bool isSelected =
                    !state.useMaterialYou && state.accentPreset == preset;
                final bool isDark =
                    Theme.of(context).brightness == Brightness.dark;
                final Color swatchColor = preset == AccentPreset.monochrome
                    ? (isDark
                        ? const Color(0xFFE0E0E0)
                        : const Color(0xFF212121))
                    : preset.color;
                final bool swatchIsDark =
                    ThemeData.estimateBrightnessForColor(swatchColor) ==
                        Brightness.dark;
                final Color darkInk =
                    isDark ? colorScheme.surface : colorScheme.onSurface;
                final Color lightInk =
                    isDark ? colorScheme.onSurface : colorScheme.surface;
                final Color checkColor = swatchIsDark ? lightInk : darkInk;

                return InkWell(
                  key: Key('preset_chip_${preset.id}'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () {
                    if (state.useMaterialYou) {
                      bloc.add(const UpdateUseMaterialYouRequested(false));
                    }
                    bloc.add(UpdateAccentPresetRequested(preset));
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: swatchColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? colorScheme.onSurface
                            : colorScheme.outlineVariant.withValues(alpha: 0.3),
                        width: isSelected ? 3.0 : 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: swatchColor.withValues(alpha: 0.35),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: isSelected
                        ? Center(
                            child: Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: checkColor,
                            ),
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleBoundsCard(
    BuildContext context,
    PreferencesState state,
    PreferencesBloc bloc,
  ) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('schedule_bounds_card'),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: styles.spacingMedium,
          vertical: styles.spacingSmall,
        ),
        child: Column(
          children: [
            // 1. Start of Day Row
            InkWell(
              key: const Key('start_of_day_tile'),
              borderRadius: BorderRadius.circular(styles.radiusSmall),
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: state.startOfDayTime,
                );
                if (picked != null) {
                  bloc.add(UpdateStartOfDayTimeRequested(picked));
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.wb_sunny_outlined, color: colorScheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Start of Day',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      key: const Key('start_of_day_picker_button'),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(styles.radiusSmall),
                        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.startOfDayTime.format(context),
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.access_time_rounded, size: 16, color: colorScheme.primary),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.2), height: 1),

            // 2. End of Day Row
            InkWell(
              key: const Key('end_of_day_tile'),
              borderRadius: BorderRadius.circular(styles.radiusSmall),
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: state.endOfDayTime,
                );
                if (picked != null) {
                  bloc.add(UpdateEndOfDayTimeRequested(picked));
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.nightlight_outlined, color: colorScheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'End of Day',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      key: const Key('end_of_day_picker_button'),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(styles.radiusSmall),
                        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.endOfDayTime.format(context),
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.access_time_rounded, size: 16, color: colorScheme.primary),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.2), height: 1),

            // 3. Start of Week Row
            InkWell(
              key: const Key('start_of_week_button'),
              borderRadius: BorderRadius.circular(styles.radiusSmall),
              onTap: () => _showStartOfWeekPicker(context, state, bloc),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.calendar_view_week_rounded, color: colorScheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Start of Week',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      key: const Key('start_of_week_picker_button'),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(styles.radiusSmall),
                        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state.firstDayOfWeek.label,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_drop_down, size: 18, color: colorScheme.primary),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.2), height: 1),

            // 4. Start of Month Row
            InkWell(
              key: const Key('start_of_month_button'),
              borderRadius: BorderRadius.circular(styles.radiusSmall),
              onTap: () => _showStartOfMonthCalendarPicker(context, state, bloc),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.date_range_rounded, color: colorScheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Start of Month',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      key: const Key('start_of_month_picker_button'),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(styles.radiusSmall),
                        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatDayWithSuffix(state.startOfMonthDay.clamp(1, 28)),
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.calendar_month_rounded, size: 16, color: colorScheme.primary),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.2), height: 1),

            // 5. Start of Year Row
            InkWell(
              key: const Key('start_of_year_button'),
              borderRadius: BorderRadius.circular(styles.radiusSmall),
              onTap: () => _showStartOfYearMonthPicker(context, state, bloc),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, color: colorScheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Start of Year',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      key: const Key('start_of_year_picker_button'),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(styles.radiusSmall),
                        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _kMonthNames[state.startOfYearMonth.clamp(1, 12) - 1],
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_drop_down, size: 18, color: colorScheme.primary),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNumberFormattingCard(
    BuildContext context,
    PreferencesState state,
    PreferencesBloc bloc,
  ) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('number_formatting_card'),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: styles.spacingMedium,
          vertical: 10,
        ),
        child: Row(
          children: [
            Icon(Icons.pin_rounded, color: colorScheme.primary, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Number System',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(styles.radiusSmall),
                border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<NumberFormatSystem>(
                  key: const Key('number_format_system_dropdown'),
                  value: state.numberFormatSystem,
                  isDense: true,
                  icon: Icon(Icons.arrow_drop_down, color: colorScheme.primary, size: 20),
                  dropdownColor: colorScheme.surfaceContainerHigh,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.primary,
                  ),
                  items: NumberFormatSystem.values.map((sys) {
                    return DropdownMenuItem<NumberFormatSystem>(
                      key: Key('number_format_option_${sys.id}'),
                      value: sys,
                      child: Text(sys.label),
                    );
                  }).toList(),
                  onChanged: (newSys) {
                    if (newSys != null) {
                      bloc.add(UpdateNumberFormatSystemRequested(newSys));
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showStartOfWeekPicker(
    BuildContext context,
    PreferencesState state,
    PreferencesBloc bloc,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    showModalBottomSheet(
      context: context,
      enableDrag: false,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    'Select Start of Week',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Divider(height: 1),
                ...FirstDayOfWeek.values.map((day) {
                  final isSelected = state.firstDayOfWeek == day;
                  return ListTile(
                    key: Key('start_of_week_chip_${day.id}'),
                    leading: Icon(
                      isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                      color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                      size: 20,
                    ),
                    title: Text(
                      day.label,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                      ),
                    ),
                    onTap: () {
                      bloc.add(UpdateFirstDayOfWeekRequested(day));
                      Navigator.of(bottomSheetContext).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDayWithSuffix(int day) {
    if (day >= 11 && day <= 13) return '${day}th';
    switch (day % 10) {
      case 1:
        return '${day}st';
      case 2:
        return '${day}nd';
      case 3:
        return '${day}rd';
      default:
        return '${day}th';
    }
  }

  void _showStartOfMonthCalendarPicker(
    BuildContext context,
    PreferencesState state,
    PreferencesBloc bloc,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: Text(
            'Select Start of Month Day',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Select which day of the month starts your monthly tracking period (1–28).',
                  style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                    ),
                    itemCount: 28,
                    itemBuilder: (context, index) {
                      final d = index + 1;
                      final isSelected = d == state.startOfMonthDay;
                      return InkResponse(
                        key: Key('start_of_month_day_$d'),
                        radius: 18,
                        onTap: () {
                          bloc.add(UpdateStartOfMonthDayRequested(d));
                          Navigator.of(dialogCtx).pop();
                        },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected ? colorScheme.primary : Colors.transparent,
                          ),
                          child: Text(
                            '$d',
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  static const List<String> _kMonthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  void _showStartOfYearMonthPicker(
    BuildContext context,
    PreferencesState state,
    PreferencesBloc bloc,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    showModalBottomSheet(
      context: context,
      enableDrag: false,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    'Select Start of Year Month',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: _kMonthNames.length,
                    itemBuilder: (context, idx) {
                      final monthNum = idx + 1;
                      final monthName = _kMonthNames[idx];
                      final isSelected = state.startOfYearMonth == monthNum;
                      return ListTile(
                        key: Key('start_of_year_month_$monthNum'),
                        leading: Icon(
                          isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                          color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                          size: 20,
                        ),
                        title: Text(
                          monthName,
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                          ),
                        ),
                        onTap: () {
                          bloc.add(UpdateStartOfYearMonthRequested(monthNum));
                          Navigator.of(bottomSheetContext).pop();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStreakCard(
    BuildContext context,
    PreferencesState state,
    PreferencesBloc bloc,
  ) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('streak_customization_card'),
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Streak animation toggle: one row
            SwitchListTile(
              key: const Key('streak_fire_animation_switch_tile'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.local_fire_department_rounded, color: colorScheme.primary, size: 20),
              title: Text(
                'Streak Fire Animation',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              value: state.animateStreakFire,
              onChanged: (bool value) {
                AppHaptics.selection();
                bloc.add(UpdateAnimateStreakFireRequested(value));
              },
            ),

            if (state.animateStreakFire) ...[
              Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 16),

              // 2. Streak thresholds: single row and compact direct input fields
              _StreakThresholdRow(
                state: state,
                bloc: bloc,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScrollingCard(
    BuildContext context,
    PreferencesState state,
    PreferencesBloc bloc,
  ) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(styles.spacingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Single SwitchListTile for Horizontal Auto-scroll (no duplicate header text)
            SwitchListTile(
              key: const Key('horizontal_auto_scroll_switch_tile'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.swipe_rounded, color: colorScheme.primary, size: 20),
              title: Text(
                'Horizontal Auto-scroll',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              value: state.autoScrollHorizontalLists,
              onChanged: (bool value) {
                AppHaptics.selection();
                bloc.add(UpdateAutoScrollHorizontalListsRequested(value));
              },
            ),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 16),

            // Toast Messages toggle
            SwitchListTile(
              key: const Key('toast_messages_switch_tile'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.notifications_active_outlined, color: colorScheme.primary, size: 20),
              title: Text(
                'Toast Messages',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              value: state.showToastMessages,
              onChanged: (bool value) {
                AppHaptics.selection();
                bloc.add(UpdateShowToastMessagesRequested(value));
              },
            ),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 16),

            // Haptic Feedback toggle
            SwitchListTile(
              key: const Key('haptic_feedback_switch_tile'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.vibration_rounded, color: colorScheme.primary, size: 20),
              title: Text(
                'Haptic Feedback',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              value: state.hapticFeedbackEnabled,
              onChanged: (bool value) {
                AppHaptics.enabled = value;
                if (value) AppHaptics.selection();
                bloc.add(UpdateHapticFeedbackEnabledRequested(value));
              },
            ),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 16),

            // Concise for All Categories toggle
            SwitchListTile(
              key: const Key('concise_across_all_categories_switch_tile'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.compress_rounded, color: colorScheme.primary, size: 20),
              title: Text(
                'Concise for All Categories',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              value: state.conciseAcrossAllCategories,
              onChanged: (bool value) {
                AppHaptics.selection();
                bloc.add(UpdateConciseAcrossAllCategoriesRequested(value));
              },
            ),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.3), height: 16),

            // Bootup Animations toggle
            SwitchListTile(
              key: const Key('bootup_animations_switch_tile'),
              contentPadding: EdgeInsets.zero,
              secondary: Icon(Icons.animation_rounded, color: colorScheme.primary, size: 20),
              title: Text(
                'Bootup Animations',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              value: state.bootupAnimations,
              onChanged: (bool value) {
                AppHaptics.selection();
                bloc.add(UpdateBootupAnimationsRequested(value));
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact single-row widget allowing user to directly enter Medium and High streak thresholds
/// with validation (Medium must be >= 1 and < High, High must be > Medium).
class _StreakThresholdRow extends StatefulWidget {
  final PreferencesState state;
  final PreferencesBloc bloc;

  const _StreakThresholdRow({
    required this.state,
    required this.bloc,
  });

  @override
  State<_StreakThresholdRow> createState() => _StreakThresholdRowState();
}

class _StreakThresholdRowState extends State<_StreakThresholdRow> {
  late TextEditingController _mediumController;
  late TextEditingController _highController;
  String? _mediumError;
  String? _highError;

  @override
  void initState() {
    super.initState();
    _mediumController = TextEditingController(text: widget.state.streakMediumThreshold.toString());
    _highController = TextEditingController(text: widget.state.streakHighThreshold.toString());
  }

  @override
  void didUpdateWidget(covariant _StreakThresholdRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.streakMediumThreshold != widget.state.streakMediumThreshold) {
      if (_mediumController.text != widget.state.streakMediumThreshold.toString()) {
        _mediumController.text = widget.state.streakMediumThreshold.toString();
      }
    }
    if (oldWidget.state.streakHighThreshold != widget.state.streakHighThreshold) {
      if (_highController.text != widget.state.streakHighThreshold.toString()) {
        _highController.text = widget.state.streakHighThreshold.toString();
      }
    }
  }

  @override
  void dispose() {
    _mediumController.dispose();
    _highController.dispose();
    super.dispose();
  }

  void _onMediumChanged(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      setState(() => _mediumError = 'Required');
      return;
    }
    final val = int.tryParse(trimmed);
    if (val == null) {
      setState(() => _mediumError = 'Enter a valid number');
      return;
    }
    if (val < 1) {
      setState(() => _mediumError = 'Must be ≥ 1');
      return;
    }
    if (val >= widget.state.streakHighThreshold) {
      setState(() => _mediumError = 'Must be < High (${widget.state.streakHighThreshold})');
      return;
    }
    setState(() => _mediumError = null);
    widget.bloc.add(UpdateStreakMediumThresholdRequested(val));
  }

  void _onHighChanged(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      setState(() => _highError = 'Required');
      return;
    }
    final val = int.tryParse(trimmed);
    if (val == null) {
      setState(() => _highError = 'Enter a valid number');
      return;
    }
    if (val <= widget.state.streakMediumThreshold) {
      setState(() => _highError = 'Must be > Medium (${widget.state.streakMediumThreshold})');
      return;
    }
    setState(() => _highError = null);
    widget.bloc.add(UpdateStreakHighThresholdRequested(val));
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).extension<AppStyles>() ?? const AppStyles();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Medium Threshold Input
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Medium (${widget.state.streakMediumThreshold}–${widget.state.streakHighThreshold - 1})',
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: const Key('streak_medium_threshold_input'),
                controller: _mediumController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: textTheme.bodyMedium,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(styles.radiusSmall),
                  ),
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  errorText: _mediumError,
                  errorMaxLines: 2,
                ),
                onChanged: _onMediumChanged,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // High Threshold Input
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'High (${widget.state.streakHighThreshold}+)',
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: const Key('streak_high_threshold_input'),
                controller: _highController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: textTheme.bodyMedium,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(styles.radiusSmall),
                  ),
                  filled: true,
                  fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  errorText: _highError,
                  errorMaxLines: 2,
                ),
                onChanged: _onHighChanged,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
