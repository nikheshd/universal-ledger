import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../models/app_preferences.dart';

abstract class PreferencesEvent extends Equatable {
  const PreferencesEvent();

  @override
  List<Object?> get props => [];
}

/// Request to load all preferences from persistence.
class LoadPreferencesRequested extends PreferencesEvent {
  const LoadPreferencesRequested();
}

/// Updates the active [ThemeMode] (dark, light, or system).
class UpdateThemeModeRequested extends PreferencesEvent {
  final ThemeMode themeMode;

  const UpdateThemeModeRequested(this.themeMode);

  @override
  List<Object?> get props => [themeMode];
}

/// Toggles Material You dynamic theming.
class UpdateUseMaterialYouRequested extends PreferencesEvent {
  final bool useMaterialYou;

  const UpdateUseMaterialYouRequested(this.useMaterialYou);

  @override
  List<Object?> get props => [useMaterialYou];
}

/// Updates the custom accent palette preset.
class UpdateAccentPresetRequested extends PreferencesEvent {
  final AccentPreset preset;

  const UpdateAccentPresetRequested(this.preset);

  @override
  List<Object?> get props => [preset];
}

/// Updates the first day of the week (Monday or Sunday).
class UpdateFirstDayOfWeekRequested extends PreferencesEvent {
  final FirstDayOfWeek firstDayOfWeek;

  const UpdateFirstDayOfWeekRequested(this.firstDayOfWeek);

  @override
  List<Object?> get props => [firstDayOfWeek];
}

/// Updates the start of day time.
class UpdateStartOfDayTimeRequested extends PreferencesEvent {
  final TimeOfDay time;

  const UpdateStartOfDayTimeRequested(this.time);

  @override
  List<Object?> get props => [time];
}

/// Updates the end of day time.
class UpdateEndOfDayTimeRequested extends PreferencesEvent {
  final TimeOfDay time;

  const UpdateEndOfDayTimeRequested(this.time);

  @override
  List<Object?> get props => [time];
}

/// Updates whether horizontal lists auto-scroll when overflowing.
class UpdateAutoScrollHorizontalListsRequested extends PreferencesEvent {
  final bool autoScrollHorizontalLists;

  const UpdateAutoScrollHorizontalListsRequested(this.autoScrollHorizontalLists);

  @override
  List<Object?> get props => [autoScrollHorizontalLists];
}

/// Updates whether toast messages are shown across the app.
class UpdateShowToastMessagesRequested extends PreferencesEvent {
  final bool showToastMessages;

  const UpdateShowToastMessagesRequested(this.showToastMessages);

  @override
  List<Object?> get props => [showToastMessages];
}

/// Updates whether haptic feedback is enabled across the app.
class UpdateHapticFeedbackEnabledRequested extends PreferencesEvent {
  final bool hapticFeedbackEnabled;

  const UpdateHapticFeedbackEnabledRequested(this.hapticFeedbackEnabled);

  @override
  List<Object?> get props => [hapticFeedbackEnabled];
}

/// Updates whether concise filter applies across all categories.
class UpdateConciseAcrossAllCategoriesRequested extends PreferencesEvent {
  final bool conciseAcrossAllCategories;

  const UpdateConciseAcrossAllCategoriesRequested(this.conciseAcrossAllCategories);

  @override
  List<Object?> get props => [conciseAcrossAllCategories];
}

/// Updates the start day of the month cycle (1-31).
class UpdateStartOfMonthDayRequested extends PreferencesEvent {
  final int startOfMonthDay;

  const UpdateStartOfMonthDayRequested(this.startOfMonthDay);

  @override
  List<Object?> get props => [startOfMonthDay];
}

/// Updates the start month of the year cycle (1-12).
class UpdateStartOfYearMonthRequested extends PreferencesEvent {
  final int startOfYearMonth;

  const UpdateStartOfYearMonthRequested(this.startOfYearMonth);

  @override
  List<Object?> get props => [startOfYearMonth];
}

/// Updates the order of settings hub cards.
class UpdateSettingsCardOrderRequested extends PreferencesEvent {
  final List<String> cardOrder;

  const UpdateSettingsCardOrderRequested(this.cardOrder);

  @override
  List<Object?> get props => [cardOrder];
}

/// Updates the compact number formatting system (Indian vs International).
class UpdateNumberFormatSystemRequested extends PreferencesEvent {
  final NumberFormatSystem numberFormatSystem;

  const UpdateNumberFormatSystemRequested(this.numberFormatSystem);

  @override
  List<Object?> get props => [numberFormatSystem];
}

/// Updates whether Home tab bootup card animations are enabled.
class UpdateBootupAnimationsRequested extends PreferencesEvent {
  final bool bootupAnimations;

  const UpdateBootupAnimationsRequested(this.bootupAnimations);

  @override
  List<Object?> get props => [bootupAnimations];
}

/// Toggles local debug logging on or off (disabled by default).
class UpdateDebugLoggingEnabledRequested extends PreferencesEvent {
  final bool enabled;

  const UpdateDebugLoggingEnabledRequested(this.enabled);

  @override
  List<Object?> get props => [enabled];
}
