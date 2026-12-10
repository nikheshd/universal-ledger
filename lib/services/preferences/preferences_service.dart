import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/app_preferences.dart';

/// Service responsible for persisting and loading user preferences
/// (ThemeMode, Material You dynamic theming, custom color presets,
/// first day of week, and date/time formats).
class PreferencesService {
  static const String keyThemeMode = 'pref_theme_mode';
  static const String keyUseMaterialYou = 'pref_use_material_you';
  static const String keyAccentPreset = 'pref_accent_preset';
  static const String keyFirstDayOfWeek = 'pref_first_day_of_week';
  static const String keyDateFormat = 'pref_date_format';
  static const String keyTimeFormat = 'pref_time_format';
  static const String keyStartOfDayTime = 'pref_start_of_day_time';
  static const String keyEndOfDayTime = 'pref_end_of_day_time';
  static const String keyStartOfMonthDay = 'pref_start_of_month_day';
  static const String keyStartOfYearMonth = 'pref_start_of_year_month';
  static const String keySettingsCardOrder = 'pref_settings_card_order';
  static const String keyAutoScrollHorizontalLists = 'pref_auto_scroll_horizontal_lists';
  static const String keyBootupAnimations = 'pref_bootup_animations';
  static const String keyHapticFeedbackEnabled = 'pref_haptic_feedback_enabled';
  static const String keyShowToastMessages = 'pref_show_toast_messages';
  static const String keyAnimateStreakFire = 'pref_animate_streak_fire';
  static const String keyStreakMediumThreshold = 'pref_streak_medium_threshold';
  static const String keyStreakHighThreshold = 'pref_streak_high_threshold';
  static const String keyStreakLowAnimation = 'pref_streak_low_animation';
  static const String keyStreakMediumAnimation = 'pref_streak_medium_animation';
  static const String keyStreakHighAnimation = 'pref_streak_high_animation';
  static const String keyConciseAcrossAllCategories = 'pref_concise_across_all_categories';
  static const String keyNumberFormatSystem = 'pref_number_format_system';
  static const String keyAutoBackupEnabled = 'pref_auto_backup_enabled';
  static const String keyAutoBackupFrequencyDays = 'pref_auto_backup_frequency_days';
  static const String keyMaxCloudBackups = 'pref_max_cloud_backups';
  static const String keyLastAutoBackupTime = 'pref_last_auto_backup_time';
  static const String keyLastSignInPromptTime = 'pref_last_sign_in_prompt_time';
  static const String keyLastNotificationPromptTime = 'pref_last_notification_prompt_time';
  static const String keyDebugLoggingEnabled = 'pref_debug_logging_enabled';

  static const int defaultSignInPromptCooldownDays = 7;

  static const int defaultStreakMediumThreshold = 3;
  static const int defaultStreakHighThreshold = 11;
  static const String defaultStreakLowAnimation = 'Calm Flame';
  static const String defaultStreakMediumAnimation = 'Fire';
  static const String defaultStreakHighAnimation = 'Soguk Seri Atesi';

  static const List<String> availableStreakAnimations = [
    'Calm Flame',
    'Fire',
    'Soguk Seri Atesi',
  ];

  /// Resolves the file asset path for a given streak animation name.
  static String getStreakAnimationAssetPath(String animationName) {
    switch (animationName) {
      case 'Fire':
        return 'assets/animations/Fire.json';
      case 'Soguk Seri Atesi':
        return 'assets/animations/Soguk Seri Atesi.json';
      case 'Calm Flame':
      default:
        return 'assets/animations/Calm Flame.json';
    }
  }

  static const List<String> allKnownKeys = [
    keyThemeMode,
    keyUseMaterialYou,
    keyAccentPreset,
    keyFirstDayOfWeek,
    keyDateFormat,
    keyTimeFormat,
    keyStartOfDayTime,
    keyEndOfDayTime,
    keyStartOfMonthDay,
    keyStartOfYearMonth,
    keySettingsCardOrder,
    keyAutoScrollHorizontalLists,
    keyBootupAnimations,
    keyHapticFeedbackEnabled,
    keyShowToastMessages,
    keyAnimateStreakFire,
    keyStreakMediumThreshold,
    keyStreakHighThreshold,
    keyStreakLowAnimation,
    keyStreakMediumAnimation,
    keyStreakHighAnimation,
    keyConciseAcrossAllCategories,
    keyNumberFormatSystem,
    keyAutoBackupEnabled,
    keyAutoBackupFrequencyDays,
    keyMaxCloudBackups,
    keyLastAutoBackupTime,
    keyLastSignInPromptTime,
    keyLastNotificationPromptTime,
  ];

  static const String _keyThemeMode = keyThemeMode;
  static const String _keyUseMaterialYou = keyUseMaterialYou;
  static const String _keyAccentPreset = keyAccentPreset;
  static const String _keyFirstDayOfWeek = keyFirstDayOfWeek;
  static const String _keyDateFormat = keyDateFormat;
  static const String _keyTimeFormat = keyTimeFormat;
  static const String _keyStartOfMonthDay = keyStartOfMonthDay;
  static const String _keyStartOfYearMonth = keyStartOfYearMonth;
  static const String _keySettingsCardOrder = keySettingsCardOrder;
  static const String _keyAutoScrollHorizontalLists = keyAutoScrollHorizontalLists;
  static const String _keyShowToastMessages = keyShowToastMessages;
  static const String _keyAnimateStreakFire = keyAnimateStreakFire;
  static const String _keyConciseAcrossAllCategories = keyConciseAcrossAllCategories;
  static const String _keyAutoBackupEnabled = keyAutoBackupEnabled;
  static const String _keyAutoBackupFrequencyDays = keyAutoBackupFrequencyDays;
  static const String _keyMaxCloudBackups = keyMaxCloudBackups;
  static const String _keyLastAutoBackupTime = keyLastAutoBackupTime;

  /// Test override for headless testing without platform channels.
  static SharedPreferences? testSharedPreferences;

  static Future<SharedPreferences> _getPrefs() async {
    if (testSharedPreferences != null) {
      return testSharedPreferences!;
    }
    return await SharedPreferences.getInstance();
  }

  /// Loads saved ThemeMode (default: [ThemeMode.dark]).
  static Future<ThemeMode> getThemeMode() async {
    try {
      final prefs = await _getPrefs();
      final modeStr = prefs.getString(_keyThemeMode);
      if (modeStr == 'light') return ThemeMode.light;
      if (modeStr == 'system') return ThemeMode.system;
      return ThemeMode.dark;
    } catch (_) {
      return ThemeMode.dark;
    }
  }

  /// Persists chosen ThemeMode.
  static Future<void> setThemeMode(ThemeMode mode) async {
    try {
      final prefs = await _getPrefs();
      final modeStr = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.system => 'system',
        ThemeMode.dark => 'dark',
      };
      await prefs.setString(_keyThemeMode, modeStr);
    } catch (_) {}
  }

  /// Loads whether Material You dynamic theming is enabled (default: true).
  static Future<bool> getUseMaterialYou() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getBool(_keyUseMaterialYou) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Persists whether Material You dynamic theming is enabled.
  static Future<void> setUseMaterialYou(bool enabled) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(_keyUseMaterialYou, enabled);
    } catch (_) {}
  }

  /// Loads chosen AccentPreset (default: [AccentPreset.monochrome]).
  static Future<AccentPreset> getAccentPreset() async {
    try {
      final prefs = await _getPrefs();
      final id = prefs.getString(_keyAccentPreset);
      return AccentPreset.fromId(id);
    } catch (_) {
      return AccentPreset.monochrome;
    }
  }

  /// Persists chosen AccentPreset.
  static Future<void> setAccentPreset(AccentPreset preset) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_keyAccentPreset, preset.id);
    } catch (_) {}
  }

  /// Loads first day of the week (default: [FirstDayOfWeek.monday]).
  static Future<FirstDayOfWeek> getFirstDayOfWeek() async {
    try {
      final prefs = await _getPrefs();
      final id = prefs.getString(_keyFirstDayOfWeek);
      return FirstDayOfWeek.fromId(id);
    } catch (_) {
      return FirstDayOfWeek.monday;
    }
  }

  /// Persists first day of the week.
  static Future<void> setFirstDayOfWeek(FirstDayOfWeek firstDay) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_keyFirstDayOfWeek, firstDay.id);
    } catch (_) {}
  }

  /// Loads date display format (default: [AppDateFormat.iso]).
  static Future<AppDateFormat> getDateFormat() async {
    try {
      final prefs = await _getPrefs();
      final id = prefs.getString(_keyDateFormat);
      return AppDateFormat.fromId(id);
    } catch (_) {
      return AppDateFormat.iso;
    }
  }

  /// Persists date display format.
  static Future<void> setDateFormat(AppDateFormat format) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_keyDateFormat, format.id);
    } catch (_) {}
  }

  /// Loads time display format (default: [AppTimeFormat.h12]).
  static Future<AppTimeFormat> getTimeFormat() async {
    try {
      final prefs = await _getPrefs();
      final id = prefs.getString(_keyTimeFormat);
      return AppTimeFormat.fromId(id);
    } catch (_) {
      return AppTimeFormat.h12;
    }
  }

  /// Persists time display format.
  static Future<void> setTimeFormat(AppTimeFormat format) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_keyTimeFormat, format.id);
    } catch (_) {}
  }

  /// Currently active in-memory number formatting system.
  static NumberFormatSystem currentNumberFormatSystem = NumberFormatSystem.indian;

  /// Loads number format system (default: [NumberFormatSystem.indian]).
  static Future<NumberFormatSystem> getNumberFormatSystem() async {
    try {
      final prefs = await _getPrefs();
      final id = prefs.getString(keyNumberFormatSystem);
      final system = NumberFormatSystem.fromId(id);
      currentNumberFormatSystem = system;
      return system;
    } catch (_) {
      return NumberFormatSystem.indian;
    }
  }

  /// Persists number format system.
  static Future<void> setNumberFormatSystem(NumberFormatSystem system) async {
    try {
      currentNumberFormatSystem = system;
      final prefs = await _getPrefs();
      await prefs.setString(keyNumberFormatSystem, system.id);
    } catch (_) {}
  }

  /// Loads start of day time (default: 00:00).
  static Future<TimeOfDay> getStartOfDayTime() async {
    try {
      final prefs = await _getPrefs();
      final str = prefs.getString(keyStartOfDayTime);
      if (str != null && str.contains(':')) {
        final parts = str.split(':');
        final h = int.tryParse(parts[0]) ?? 0;
        final m = int.tryParse(parts[1]) ?? 0;
        return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
      }
      return const TimeOfDay(hour: 0, minute: 0);
    } catch (_) {
      return const TimeOfDay(hour: 0, minute: 0);
    }
  }

  /// Persists start of day time.
  static Future<void> setStartOfDayTime(TimeOfDay time) async {
    try {
      final prefs = await _getPrefs();
      final str = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      await prefs.setString(keyStartOfDayTime, str);
    } catch (_) {}
  }

  /// Loads end of day time (default: 23:59).
  static Future<TimeOfDay> getEndOfDayTime() async {
    try {
      final prefs = await _getPrefs();
      final str = prefs.getString(keyEndOfDayTime);
      if (str != null && str.contains(':')) {
        final parts = str.split(':');
        final h = int.tryParse(parts[0]) ?? 23;
        final m = int.tryParse(parts[1]) ?? 59;
        return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
      }
      return const TimeOfDay(hour: 23, minute: 59);
    } catch (_) {
      return const TimeOfDay(hour: 23, minute: 59);
    }
  }

  /// Persists end of day time.
  static Future<void> setEndOfDayTime(TimeOfDay time) async {
    try {
      final prefs = await _getPrefs();
      final str = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      await prefs.setString(keyEndOfDayTime, str);
    } catch (_) {}
  }

  /// Loads start day of the month (1-28, default: 1).
  static Future<int> getStartOfMonthDay() async {
    try {
      final prefs = await _getPrefs();
      final day = prefs.getInt(_keyStartOfMonthDay) ?? 1;
      return day.clamp(1, 28);
    } catch (_) {
      return 1;
    }
  }

  /// Persists start day of the month (1-28).
  static Future<void> setStartOfMonthDay(int day) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setInt(_keyStartOfMonthDay, day.clamp(1, 28));
    } catch (_) {}
  }

  /// Loads start month of the year (1-12, default: 1 = January).
  static Future<int> getStartOfYearMonth() async {
    try {
      final prefs = await _getPrefs();
      final month = prefs.getInt(_keyStartOfYearMonth) ?? 1;
      return month.clamp(1, 12);
    } catch (_) {
      return 1;
    }
  }

  /// Persists start month of the year (1-12).
  static Future<void> setStartOfYearMonth(int month) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setInt(_keyStartOfYearMonth, month.clamp(1, 12));
    } catch (_) {}
  }

  static const List<String> kDefaultSettingsCardOrder = [
    'goals',
    'dashboards',
    'automations',
    'notifications',
    'log_history',
    'data_storage',
    'cloud_sync',
    'customization',
    'privacy',
    'help',
    'about',
  ];

  /// Loads custom order of settings cards.
  static Future<List<String>> getSettingsCardOrder() async {
    try {
      final prefs = await _getPrefs();
      final list = prefs.getStringList(_keySettingsCardOrder);
      if (list != null && list.isNotEmpty) {
        final result = <String>[...list];
        for (final item in kDefaultSettingsCardOrder) {
          if (!result.contains(item)) result.add(item);
        }
        return result;
      }
      return kDefaultSettingsCardOrder;
    } catch (_) {
      return kDefaultSettingsCardOrder;
    }
  }

  /// Persists custom order of settings cards.
  static Future<void> setSettingsCardOrder(List<String> order) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setStringList(_keySettingsCardOrder, order);
    } catch (_) {}
  }

  /// Loads whether horizontal lists should automatically scroll (default: true).
  static Future<bool> getAutoScrollHorizontalLists() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getBool(_keyAutoScrollHorizontalLists) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Persists whether horizontal lists should automatically scroll.
  static Future<void> setAutoScrollHorizontalLists(bool enabled) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(_keyAutoScrollHorizontalLists, enabled);
    } catch (_) {}
  }

  /// Loads whether home bootup animations are enabled (default: true).
  static Future<bool> getBootupAnimations() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getBool(keyBootupAnimations) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Persists whether home bootup animations are enabled.
  static Future<void> setBootupAnimations(bool enabled) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(keyBootupAnimations, enabled);
    } catch (_) {}
  }

  /// Loads whether haptic feedback across the app is enabled (default: true).
  static Future<bool> getHapticFeedbackEnabled() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getBool(keyHapticFeedbackEnabled) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Persists whether haptic feedback across the app is enabled.
  static Future<void> setHapticFeedbackEnabled(bool enabled) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(keyHapticFeedbackEnabled, enabled);
    } catch (_) {}
  }

  /// Loads whether toast messages across the app are enabled (default: true).
  static Future<bool> getShowToastMessages() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getBool(_keyShowToastMessages) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Persists whether toast messages across the app are enabled.
  static Future<void> setShowToastMessages(bool enabled) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(_keyShowToastMessages, enabled);
    } catch (_) {}
  }

  /// Loads whether streak fire icon animation is enabled (default: true).
  static Future<bool> getAnimateStreakFire() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getBool(_keyAnimateStreakFire) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Persists whether streak fire icon animation is enabled.
  static Future<void> setAnimateStreakFire(bool enabled) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(_keyAnimateStreakFire, enabled);
    } catch (_) {}
  }

  /// Loads the streak count threshold for medium heat tier (default: 3).
  static Future<int> getStreakMediumThreshold() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getInt(keyStreakMediumThreshold) ?? defaultStreakMediumThreshold;
    } catch (_) {
      return defaultStreakMediumThreshold;
    }
  }

  /// Persists the streak count threshold for medium heat tier.
  static Future<void> setStreakMediumThreshold(int threshold) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setInt(keyStreakMediumThreshold, threshold);
    } catch (_) {}
  }

  /// Loads the streak count threshold for high heat tier (default: 7).
  static Future<int> getStreakHighThreshold() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getInt(keyStreakHighThreshold) ?? defaultStreakHighThreshold;
    } catch (_) {
      return defaultStreakHighThreshold;
    }
  }

  /// Persists the streak count threshold for high heat tier.
  static Future<void> setStreakHighThreshold(int threshold) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setInt(keyStreakHighThreshold, threshold);
    } catch (_) {}
  }

  /// Loads the animation asset name for low streak tier (default: 'Calm Flame').
  static Future<String> getStreakLowAnimation() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getString(keyStreakLowAnimation) ?? defaultStreakLowAnimation;
    } catch (_) {
      return defaultStreakLowAnimation;
    }
  }

  /// Persists the animation asset name for low streak tier.
  static Future<void> setStreakLowAnimation(String name) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(keyStreakLowAnimation, name);
    } catch (_) {}
  }

  /// Loads the animation asset name for medium streak tier (default: 'Fire').
  static Future<String> getStreakMediumAnimation() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getString(keyStreakMediumAnimation) ?? defaultStreakMediumAnimation;
    } catch (_) {
      return defaultStreakMediumAnimation;
    }
  }

  /// Persists the animation asset name for medium streak tier.
  static Future<void> setStreakMediumAnimation(String name) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(keyStreakMediumAnimation, name);
    } catch (_) {}
  }

  /// Loads the animation asset name for high streak tier (default: 'Soguk Seri Atesi').
  static Future<String> getStreakHighAnimation() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getString(keyStreakHighAnimation) ?? defaultStreakHighAnimation;
    } catch (_) {
      return defaultStreakHighAnimation;
    }
  }

  /// Persists the animation asset name for high streak tier.
  static Future<void> setStreakHighAnimation(String name) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(keyStreakHighAnimation, name);
    } catch (_) {}
  }

  /// Loads whether auto backup to cloud is enabled (default: true).
  static Future<bool> getAutoBackupEnabled() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getBool(_keyAutoBackupEnabled) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Persists whether auto backup to cloud is enabled.
  static Future<void> setAutoBackupEnabled(bool enabled) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(_keyAutoBackupEnabled, enabled);
    } catch (_) {}
  }

  /// Loads whether concise filter applies across all categories (default: false).
  static Future<bool> getConciseAcrossAllCategories() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getBool(_keyConciseAcrossAllCategories) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Persists whether concise filter applies across all categories.
  static Future<void> setConciseAcrossAllCategories(bool enabled) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(_keyConciseAcrossAllCategories, enabled);
    } catch (_) {}
  }

  /// Loads auto backup frequency in days (default: 7 days).
  static Future<int> getAutoBackupFrequencyDays() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getInt(_keyAutoBackupFrequencyDays) ?? 7;
    } catch (_) {
      return 7;
    }
  }

  /// Persists auto backup frequency in days.
  static Future<void> setAutoBackupFrequencyDays(int days) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setInt(_keyAutoBackupFrequencyDays, days);
    } catch (_) {}
  }

  /// Loads maximum number of cloud backups to retain (default: 5).
  static Future<int> getMaxCloudBackups() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getInt(_keyMaxCloudBackups) ?? 5;
    } catch (_) {
      return 5;
    }
  }

  /// Persists maximum number of cloud backups to retain.
  static Future<void> setMaxCloudBackups(int maxBackups) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setInt(_keyMaxCloudBackups, maxBackups);
    } catch (_) {}
  }

  /// Loads the timestamp of the last successful auto backup.
  static Future<DateTime?> getLastAutoBackupTime() async {
    try {
      final prefs = await _getPrefs();
      final str = prefs.getString(_keyLastAutoBackupTime);
      if (str != null) return DateTime.tryParse(str);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Persists the timestamp of the last successful auto backup.
  static Future<void> setLastAutoBackupTime(DateTime time) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(_keyLastAutoBackupTime, time.toIso8601String());
    } catch (_) {}
  }

  /// Loads the timestamp when the user was last prompted to sign in with Google.
  static Future<DateTime?> getLastSignInPromptTime() async {
    try {
      final prefs = await _getPrefs();
      final str = prefs.getString(keyLastSignInPromptTime);
      if (str != null) return DateTime.tryParse(str);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Persists the timestamp when the user was last prompted to sign in with Google.
  static Future<void> setLastSignInPromptTime(DateTime time) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(keyLastSignInPromptTime, time.toIso8601String());
    } catch (_) {}
  }

  /// Returns `true` if [lastPrompt] is `null` or [cooldownDays] have elapsed.
  static bool _shouldShowPromptWithCooldown(
    DateTime? lastPrompt,
    DateTime? now,
    int cooldownDays,
  ) {
    if (lastPrompt == null) return true;
    final current = now ?? DateTime.now();
    return current.difference(lastPrompt) >= Duration(days: cooldownDays);
  }

  /// Returns `true` if the sign-in prompt has never been shown or [cooldownDays]
  /// have elapsed since the last prompt.
  static Future<bool> shouldShowSignInPrompt({
    DateTime? now,
    int cooldownDays = defaultSignInPromptCooldownDays,
  }) async {
    final lastPrompt = await getLastSignInPromptTime();
    return _shouldShowPromptWithCooldown(lastPrompt, now, cooldownDays);
  }

  /// Loads the timestamp when the user was last prompted for notification permission.
  static Future<DateTime?> getLastNotificationPromptTime() async {
    try {
      final prefs = await _getPrefs();
      final str = prefs.getString(keyLastNotificationPromptTime);
      if (str != null) return DateTime.tryParse(str);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Persists the timestamp when the user was last prompted for notification permission.
  static Future<void> setLastNotificationPromptTime(DateTime time) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setString(keyLastNotificationPromptTime, time.toIso8601String());
    } catch (_) {}
  }

  /// Returns `true` if the notification permission prompt has never been shown
  /// or [cooldownDays] have elapsed since the last prompt.
  static Future<bool> shouldShowNotificationPrompt({
    DateTime? now,
    int cooldownDays = defaultSignInPromptCooldownDays,
  }) async {
    final lastPrompt = await getLastNotificationPromptTime();
    return _shouldShowPromptWithCooldown(lastPrompt, now, cooldownDays);
  }

  /// Loads whether local debug logging is enabled (default: false).
  static Future<bool> getDebugLoggingEnabled() async {
    try {
      final prefs = await _getPrefs();
      return prefs.getBool(keyDebugLoggingEnabled) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Persists whether local debug logging is enabled.
  static Future<void> setDebugLoggingEnabled(bool enabled) async {
    try {
      final prefs = await _getPrefs();
      await prefs.setBool(keyDebugLoggingEnabled, enabled);
    } catch (_) {}
  }
}
