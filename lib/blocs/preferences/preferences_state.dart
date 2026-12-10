import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../models/app_preferences.dart';
import '../../services/preferences/preferences_service.dart';

class PreferencesState extends Equatable {
  final ThemeMode themeMode;
  final bool useMaterialYou;
  final AccentPreset accentPreset;
  final FirstDayOfWeek firstDayOfWeek;
  final AppDateFormat dateFormat;
  final AppTimeFormat timeFormat;
  final TimeOfDay startOfDayTime;
  final TimeOfDay endOfDayTime;
  final bool autoScrollHorizontalLists;
  final bool bootupAnimations;
  final bool hapticFeedbackEnabled;
  final bool showToastMessages;
  final bool animateStreakFire;
  final int streakMediumThreshold;
  final int streakHighThreshold;
  final String streakLowAnimation;
  final String streakMediumAnimation;
  final String streakHighAnimation;
  final bool conciseAcrossAllCategories;
  final int startOfMonthDay;
  final int startOfYearMonth;
  final List<String> settingsCardOrder;
  final NumberFormatSystem numberFormatSystem;
  final bool debugLoggingEnabled;
  final bool isLoaded;

  const PreferencesState({
    this.themeMode = ThemeMode.dark,
    this.useMaterialYou = true,
    this.accentPreset = AccentPreset.monochrome,
    this.firstDayOfWeek = FirstDayOfWeek.monday,
    this.dateFormat = AppDateFormat.iso,
    this.timeFormat = AppTimeFormat.h12,
    this.startOfDayTime = const TimeOfDay(hour: 0, minute: 0),
    this.endOfDayTime = const TimeOfDay(hour: 23, minute: 59),
    this.autoScrollHorizontalLists = false,
    this.bootupAnimations = true,
    this.hapticFeedbackEnabled = true,
    this.showToastMessages = true,
    this.animateStreakFire = true,
    this.streakMediumThreshold = PreferencesService.defaultStreakMediumThreshold,
    this.streakHighThreshold = PreferencesService.defaultStreakHighThreshold,
    this.streakLowAnimation = PreferencesService.defaultStreakLowAnimation,
    this.streakMediumAnimation = PreferencesService.defaultStreakMediumAnimation,
    this.streakHighAnimation = PreferencesService.defaultStreakHighAnimation,
    this.conciseAcrossAllCategories = true,
    this.startOfMonthDay = 1,
    this.startOfYearMonth = 1,
    this.settingsCardOrder = PreferencesService.kDefaultSettingsCardOrder,
    this.numberFormatSystem = NumberFormatSystem.indian,
    this.debugLoggingEnabled = false,
    this.isLoaded = false,
  });

  PreferencesState copyWith({
    ThemeMode? themeMode,
    bool? useMaterialYou,
    AccentPreset? accentPreset,
    FirstDayOfWeek? firstDayOfWeek,
    AppDateFormat? dateFormat,
    AppTimeFormat? timeFormat,
    TimeOfDay? startOfDayTime,
    TimeOfDay? endOfDayTime,
    bool? autoScrollHorizontalLists,
    bool? bootupAnimations,
    bool? hapticFeedbackEnabled,
    bool? showToastMessages,
    bool? animateStreakFire,
    int? streakMediumThreshold,
    int? streakHighThreshold,
    String? streakLowAnimation,
    String? streakMediumAnimation,
    String? streakHighAnimation,
    bool? conciseAcrossAllCategories,
    int? startOfMonthDay,
    int? startOfYearMonth,
    List<String>? settingsCardOrder,
    NumberFormatSystem? numberFormatSystem,
    bool? debugLoggingEnabled,
    bool? isLoaded,
  }) {
    return PreferencesState(
      themeMode: themeMode ?? this.themeMode,
      useMaterialYou: useMaterialYou ?? this.useMaterialYou,
      accentPreset: accentPreset ?? this.accentPreset,
      firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
      dateFormat: dateFormat ?? this.dateFormat,
      timeFormat: timeFormat ?? this.timeFormat,
      startOfDayTime: startOfDayTime ?? this.startOfDayTime,
      endOfDayTime: endOfDayTime ?? this.endOfDayTime,
      autoScrollHorizontalLists: autoScrollHorizontalLists ?? this.autoScrollHorizontalLists,
      bootupAnimations: bootupAnimations ?? this.bootupAnimations,
      hapticFeedbackEnabled: hapticFeedbackEnabled ?? this.hapticFeedbackEnabled,
      showToastMessages: showToastMessages ?? this.showToastMessages,
      animateStreakFire: animateStreakFire ?? this.animateStreakFire,
      streakMediumThreshold: streakMediumThreshold ?? this.streakMediumThreshold,
      streakHighThreshold: streakHighThreshold ?? this.streakHighThreshold,
      streakLowAnimation: streakLowAnimation ?? this.streakLowAnimation,
      streakMediumAnimation: streakMediumAnimation ?? this.streakMediumAnimation,
      streakHighAnimation: streakHighAnimation ?? this.streakHighAnimation,
      conciseAcrossAllCategories: conciseAcrossAllCategories ?? this.conciseAcrossAllCategories,
      startOfMonthDay: startOfMonthDay ?? this.startOfMonthDay,
      startOfYearMonth: startOfYearMonth ?? this.startOfYearMonth,
      settingsCardOrder: settingsCardOrder ?? this.settingsCardOrder,
      numberFormatSystem: numberFormatSystem ?? this.numberFormatSystem,
      debugLoggingEnabled: debugLoggingEnabled ?? this.debugLoggingEnabled,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }

  /// Formats date according to active user preference.
  String formatDate(DateTime dt) => dateFormat.format(dt);

  /// Formats time according to active user preference.
  String formatTime(DateTime dt) => timeFormat.format(dt);

  /// Formats combined date and time according to active user preferences.
  String formatDateTime(DateTime dt) => '${formatDate(dt)} • ${formatTime(dt)}';

  @override
  List<Object?> get props => [
        themeMode,
        useMaterialYou,
        accentPreset,
        firstDayOfWeek,
        dateFormat,
        timeFormat,
        startOfDayTime,
        endOfDayTime,
        autoScrollHorizontalLists,
        bootupAnimations,
        hapticFeedbackEnabled,
        showToastMessages,
        animateStreakFire,
        streakMediumThreshold,
        streakHighThreshold,
        streakLowAnimation,
        streakMediumAnimation,
        streakHighAnimation,
        conciseAcrossAllCategories,
        startOfMonthDay,
        startOfYearMonth,
        settingsCardOrder,
        numberFormatSystem,
        debugLoggingEnabled,
        isLoaded,
      ];
}
