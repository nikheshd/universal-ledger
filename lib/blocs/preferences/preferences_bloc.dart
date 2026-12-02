import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/logging/app_logger.dart';
import '../../services/preferences/preferences_service.dart';
import '../../utils/app_haptics.dart';
import '../../widgets/app_notification.dart';
import 'preferences_event.dart';
import 'preferences_state.dart';

export 'preferences_event.dart';
export 'preferences_state.dart';

class PreferencesBloc extends Bloc<PreferencesEvent, PreferencesState> {
  PreferencesBloc() : super(const PreferencesState()) {
    on<LoadPreferencesRequested>(_onLoadPreferencesRequested);
    on<UpdateThemeModeRequested>(_onUpdateThemeModeRequested);
    on<UpdateUseMaterialYouRequested>(_onUpdateUseMaterialYouRequested);
    on<UpdateAccentPresetRequested>(_onUpdateAccentPresetRequested);
    on<UpdateFirstDayOfWeekRequested>(_onUpdateFirstDayOfWeekRequested);
    on<UpdateDateFormatRequested>(_onUpdateDateFormatRequested);
    on<UpdateTimeFormatRequested>(_onUpdateTimeFormatRequested);
    on<UpdateStartOfDayTimeRequested>(_onUpdateStartOfDayTimeRequested);
    on<UpdateEndOfDayTimeRequested>(_onUpdateEndOfDayTimeRequested);
    on<UpdateAutoScrollHorizontalListsRequested>(_onUpdateAutoScrollHorizontalListsRequested);
    on<UpdateHapticFeedbackEnabledRequested>(_onUpdateHapticFeedbackEnabledRequested);
    on<UpdateShowToastMessagesRequested>(_onUpdateShowToastMessagesRequested);
    on<UpdateAnimateStreakFireRequested>(_onUpdateAnimateStreakFireRequested);
    on<UpdateStreakMediumThresholdRequested>(_onUpdateStreakMediumThresholdRequested);
    on<UpdateStreakHighThresholdRequested>(_onUpdateStreakHighThresholdRequested);
    on<UpdateStreakLowAnimationRequested>(_onUpdateStreakLowAnimationRequested);
    on<UpdateStreakMediumAnimationRequested>(_onUpdateStreakMediumAnimationRequested);
    on<UpdateStreakHighAnimationRequested>(_onUpdateStreakHighAnimationRequested);
    on<UpdateConciseAcrossAllCategoriesRequested>(_onUpdateConciseAcrossAllCategoriesRequested);
    on<UpdateStartOfMonthDayRequested>(_onUpdateStartOfMonthDayRequested);
    on<UpdateStartOfYearMonthRequested>(_onUpdateStartOfYearMonthRequested);
    on<UpdateSettingsCardOrderRequested>(_onUpdateSettingsCardOrderRequested);
    on<UpdateNumberFormatSystemRequested>(_onUpdateNumberFormatSystemRequested);
    on<UpdateBootupAnimationsRequested>(_onUpdateBootupAnimationsRequested);
    on<UpdateDebugLoggingEnabledRequested>(_onUpdateDebugLoggingEnabledRequested);
  }

  Future<void> _onLoadPreferencesRequested(
    LoadPreferencesRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    final themeMode = await PreferencesService.getThemeMode();
    final useMaterialYou = await PreferencesService.getUseMaterialYou();
    final accentPreset = await PreferencesService.getAccentPreset();
    final firstDayOfWeek = await PreferencesService.getFirstDayOfWeek();
    final dateFormat = await PreferencesService.getDateFormat();
    final timeFormat = await PreferencesService.getTimeFormat();
    final startOfDayTime = await PreferencesService.getStartOfDayTime();
    final endOfDayTime = await PreferencesService.getEndOfDayTime();
    final autoScroll = await PreferencesService.getAutoScrollHorizontalLists();
    final bootupAnimations = await PreferencesService.getBootupAnimations();
    final hapticFeedbackEnabled = await PreferencesService.getHapticFeedbackEnabled();
    final showToastMessages = await PreferencesService.getShowToastMessages();
    final animateStreakFire = await PreferencesService.getAnimateStreakFire();
    final streakMediumThreshold = await PreferencesService.getStreakMediumThreshold();
    final streakHighThreshold = await PreferencesService.getStreakHighThreshold();
    final streakLowAnimation = await PreferencesService.getStreakLowAnimation();
    final streakMediumAnimation = await PreferencesService.getStreakMediumAnimation();
    final streakHighAnimation = await PreferencesService.getStreakHighAnimation();
    final conciseAcrossAll = await PreferencesService.getConciseAcrossAllCategories();
    final startOfMonthDay = await PreferencesService.getStartOfMonthDay();
    final startOfYearMonth = await PreferencesService.getStartOfYearMonth();
    final settingsCardOrder = await PreferencesService.getSettingsCardOrder();
    final numberFormatSystem = await PreferencesService.getNumberFormatSystem();
    final debugLoggingEnabled = await PreferencesService.getDebugLoggingEnabled();

    AppHaptics.enabled = hapticFeedbackEnabled;
    AppNotification.showToasts = showToastMessages;
    await AppLogger.instance.setEnabled(debugLoggingEnabled);

    emit(state.copyWith(
      themeMode: themeMode,
      useMaterialYou: useMaterialYou,
      accentPreset: accentPreset,
      firstDayOfWeek: firstDayOfWeek,
      dateFormat: dateFormat,
      timeFormat: timeFormat,
      startOfDayTime: startOfDayTime,
      endOfDayTime: endOfDayTime,
      autoScrollHorizontalLists: autoScroll,
      bootupAnimations: bootupAnimations,
      hapticFeedbackEnabled: hapticFeedbackEnabled,
      showToastMessages: showToastMessages,
      animateStreakFire: animateStreakFire,
      streakMediumThreshold: streakMediumThreshold,
      streakHighThreshold: streakHighThreshold,
      streakLowAnimation: streakLowAnimation,
      streakMediumAnimation: streakMediumAnimation,
      streakHighAnimation: streakHighAnimation,
      conciseAcrossAllCategories: conciseAcrossAll,
      startOfMonthDay: startOfMonthDay,
      startOfYearMonth: startOfYearMonth,
      settingsCardOrder: settingsCardOrder,
      numberFormatSystem: numberFormatSystem,
      debugLoggingEnabled: debugLoggingEnabled,
      isLoaded: true,
    ));
  }

  Future<void> _onUpdateThemeModeRequested(
    UpdateThemeModeRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(themeMode: event.themeMode));
    await PreferencesService.setThemeMode(event.themeMode);
  }

  Future<void> _onUpdateUseMaterialYouRequested(
    UpdateUseMaterialYouRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(useMaterialYou: event.useMaterialYou));
    await PreferencesService.setUseMaterialYou(event.useMaterialYou);
  }

  Future<void> _onUpdateAccentPresetRequested(
    UpdateAccentPresetRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    // When user explicitly selects a custom preset, update preset
    emit(state.copyWith(
      accentPreset: event.preset,
    ));
    await PreferencesService.setAccentPreset(event.preset);
  }

  Future<void> _onUpdateFirstDayOfWeekRequested(
    UpdateFirstDayOfWeekRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(firstDayOfWeek: event.firstDayOfWeek));
    await PreferencesService.setFirstDayOfWeek(event.firstDayOfWeek);
  }

  Future<void> _onUpdateDateFormatRequested(
    UpdateDateFormatRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(dateFormat: event.dateFormat));
    await PreferencesService.setDateFormat(event.dateFormat);
  }

  Future<void> _onUpdateTimeFormatRequested(
    UpdateTimeFormatRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(timeFormat: event.timeFormat));
    await PreferencesService.setTimeFormat(event.timeFormat);
  }

  Future<void> _onUpdateStartOfDayTimeRequested(
    UpdateStartOfDayTimeRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(startOfDayTime: event.time));
    await PreferencesService.setStartOfDayTime(event.time);
  }

  Future<void> _onUpdateEndOfDayTimeRequested(
    UpdateEndOfDayTimeRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(endOfDayTime: event.time));
    await PreferencesService.setEndOfDayTime(event.time);
  }

  Future<void> _onUpdateAutoScrollHorizontalListsRequested(
    UpdateAutoScrollHorizontalListsRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(autoScrollHorizontalLists: event.autoScrollHorizontalLists));
    await PreferencesService.setAutoScrollHorizontalLists(event.autoScrollHorizontalLists);
  }

  Future<void> _onUpdateHapticFeedbackEnabledRequested(
    UpdateHapticFeedbackEnabledRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    AppHaptics.enabled = event.hapticFeedbackEnabled;
    emit(state.copyWith(hapticFeedbackEnabled: event.hapticFeedbackEnabled));
    await PreferencesService.setHapticFeedbackEnabled(event.hapticFeedbackEnabled);
  }

  Future<void> _onUpdateShowToastMessagesRequested(
    UpdateShowToastMessagesRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    AppNotification.showToasts = event.showToastMessages;
    emit(state.copyWith(showToastMessages: event.showToastMessages));
    await PreferencesService.setShowToastMessages(event.showToastMessages);
  }

  Future<void> _onUpdateAnimateStreakFireRequested(
    UpdateAnimateStreakFireRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(animateStreakFire: event.animateStreakFire));
    await PreferencesService.setAnimateStreakFire(event.animateStreakFire);
  }

  Future<void> _onUpdateStreakMediumThresholdRequested(
    UpdateStreakMediumThresholdRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(streakMediumThreshold: event.threshold));
    await PreferencesService.setStreakMediumThreshold(event.threshold);
  }

  Future<void> _onUpdateStreakHighThresholdRequested(
    UpdateStreakHighThresholdRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(streakHighThreshold: event.threshold));
    await PreferencesService.setStreakHighThreshold(event.threshold);
  }

  Future<void> _onUpdateStreakLowAnimationRequested(
    UpdateStreakLowAnimationRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(streakLowAnimation: event.animationName));
    await PreferencesService.setStreakLowAnimation(event.animationName);
  }

  Future<void> _onUpdateStreakMediumAnimationRequested(
    UpdateStreakMediumAnimationRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(streakMediumAnimation: event.animationName));
    await PreferencesService.setStreakMediumAnimation(event.animationName);
  }

  Future<void> _onUpdateStreakHighAnimationRequested(
    UpdateStreakHighAnimationRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(streakHighAnimation: event.animationName));
    await PreferencesService.setStreakHighAnimation(event.animationName);
  }

  Future<void> _onUpdateConciseAcrossAllCategoriesRequested(
    UpdateConciseAcrossAllCategoriesRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(conciseAcrossAllCategories: event.conciseAcrossAllCategories));
    await PreferencesService.setConciseAcrossAllCategories(event.conciseAcrossAllCategories);
  }

  Future<void> _onUpdateStartOfMonthDayRequested(
    UpdateStartOfMonthDayRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(startOfMonthDay: event.startOfMonthDay));
    await PreferencesService.setStartOfMonthDay(event.startOfMonthDay);
  }

  Future<void> _onUpdateStartOfYearMonthRequested(
    UpdateStartOfYearMonthRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(startOfYearMonth: event.startOfYearMonth));
    await PreferencesService.setStartOfYearMonth(event.startOfYearMonth);
  }

  Future<void> _onUpdateSettingsCardOrderRequested(
    UpdateSettingsCardOrderRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(settingsCardOrder: event.cardOrder));
    await PreferencesService.setSettingsCardOrder(event.cardOrder);
  }

  Future<void> _onUpdateNumberFormatSystemRequested(
    UpdateNumberFormatSystemRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(numberFormatSystem: event.numberFormatSystem));
    await PreferencesService.setNumberFormatSystem(event.numberFormatSystem);
  }

  Future<void> _onUpdateBootupAnimationsRequested(
    UpdateBootupAnimationsRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(bootupAnimations: event.bootupAnimations));
    await PreferencesService.setBootupAnimations(event.bootupAnimations);
  }

  Future<void> _onUpdateDebugLoggingEnabledRequested(
    UpdateDebugLoggingEnabledRequested event,
    Emitter<PreferencesState> emit,
  ) async {
    emit(state.copyWith(debugLoggingEnabled: event.enabled));
    await PreferencesService.setDebugLoggingEnabled(event.enabled);
    await AppLogger.instance.setEnabled(event.enabled);
  }
}
