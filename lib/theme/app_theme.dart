import 'package:flutter/material.dart';
import '../utils/slide_page_route.dart';

class AppStyles extends ThemeExtension<AppStyles> {
  final double radiusSmall;
  final double radiusMedium;
  final double radiusLarge;

  final double spacingSmall;
  final double spacingMedium;
  final double spacingLarge;

  final double iconSizeSmall;
  final double iconSizeMedium;
  final double iconSizeLarge;

  const AppStyles({
    this.radiusSmall = 16.0,
    this.radiusMedium = 24.0,
    this.radiusLarge = 28.0,
    this.spacingSmall = 8.0,
    this.spacingMedium = 16.0,
    this.spacingLarge = 24.0,
    this.iconSizeSmall = 20.0,
    this.iconSizeMedium = 24.0,
    this.iconSizeLarge = 28.0,
  });

  @override
  ThemeExtension<AppStyles> copyWith({
    double? radiusSmall,
    double? radiusMedium,
    double? radiusLarge,
    double? spacingSmall,
    double? spacingMedium,
    double? spacingLarge,
    double? iconSizeSmall,
    double? iconSizeMedium,
    double? iconSizeLarge,
  }) {
    return AppStyles(
      radiusSmall: radiusSmall ?? this.radiusSmall,
      radiusMedium: radiusMedium ?? this.radiusMedium,
      radiusLarge: radiusLarge ?? this.radiusLarge,
      spacingSmall: spacingSmall ?? this.spacingSmall,
      spacingMedium: spacingMedium ?? this.spacingMedium,
      spacingLarge: spacingLarge ?? this.spacingLarge,
      iconSizeSmall: iconSizeSmall ?? this.iconSizeSmall,
      iconSizeMedium: iconSizeMedium ?? this.iconSizeMedium,
      iconSizeLarge: iconSizeLarge ?? this.iconSizeLarge,
    );
  }

  @override
  ThemeExtension<AppStyles> lerp(ThemeExtension<AppStyles>? other, double t) {
    if (other is! AppStyles) return this;
    return AppStyles(
      radiusSmall: (radiusSmall + (other.radiusSmall - radiusSmall) * t),
      radiusMedium: (radiusMedium + (other.radiusMedium - radiusMedium) * t),
      radiusLarge: (radiusLarge + (other.radiusLarge - radiusLarge) * t),
      spacingSmall: (spacingSmall + (other.spacingSmall - spacingSmall) * t),
      spacingMedium: (spacingMedium + (other.spacingMedium - spacingMedium) * t),
      spacingLarge: (spacingLarge + (other.spacingLarge - spacingLarge) * t),
      iconSizeSmall: (iconSizeSmall + (other.iconSizeSmall - iconSizeSmall) * t),
      iconSizeMedium: (iconSizeMedium + (other.iconSizeMedium - iconSizeMedium) * t),
      iconSizeLarge: (iconSizeLarge + (other.iconSizeLarge - iconSizeLarge) * t),
    );
  }
}

class AppTheme {
  /// Default dark theme for tests and initial bootstrap before preferences load.
  static ThemeData get darkTheme => buildTheme(brightness: Brightness.dark);

  /// Default light theme.
  static ThemeData get lightTheme => buildTheme(brightness: Brightness.light);

  /// Dynamically builds a Material 3 [ThemeData] respecting [brightness],
  /// [dynamicColorScheme] (if supplied by Material You / dynamic_color),
  /// or custom [seedColor] (from selected [AccentPreset]).
  static ThemeData buildTheme({
    required Brightness brightness,
    ColorScheme? dynamicColorScheme,
    Color? seedColor,
    bool isMonochrome = false,
  }) {
    final bool isDark = brightness == Brightness.dark;
    final bool useMonochrome =
        isMonochrome || (seedColor == null && dynamicColorScheme == null);

    final effectiveSeed = useMonochrome
        ? (isDark ? const Color(0xFFE0E0E0) : const Color(0xFF1C1C1C))
        : (seedColor ?? (isDark ? const Color(0xFFB39DDB) : const Color(0xFF7E57C2)));

    final colorScheme = dynamicColorScheme ??
        ColorScheme.fromSeed(
          brightness: brightness,
          seedColor: effectiveSeed,
          dynamicSchemeVariant: useMonochrome
              ? DynamicSchemeVariant.monochrome
              : DynamicSchemeVariant.tonalSpot,
          surface: useMonochrome
              ? (isDark ? const Color(0xFF161616) : const Color(0xFFFAFAFA))
              : (isDark ? const Color(0xFF1C1920) : const Color(0xFFFBF8FD)),
        );

    final scaffoldBackground = useMonochrome
        ? (isDark ? const Color(0xFF0E0E0E) : const Color(0xFFF3F3F3))
        : (isDark ? const Color(0xFF110E15) : const Color(0xFFF6F3F9));

    const styles = AppStyles();

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: scaffoldBackground,
      colorScheme: colorScheme,
      extensions: const [styles],
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(styles.radiusMedium)),
        ),
        color: colorScheme.surfaceContainerHighest,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(styles.radiusLarge)),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(styles.radiusLarge)),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        hintStyle: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.35)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(styles.radiusSmall)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(styles.radiusSmall)),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(styles.radiusSmall)),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: styles.spacingMedium,
          vertical: styles.spacingSmall,
        ),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary.withValues(alpha: 0.5);
          }
          return null;
        }),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return null;
        }),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(fontWeight: FontWeight.bold),
        titleMedium: TextStyle(fontWeight: FontWeight.w600),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color(0xFF322F35),
        contentTextStyle: TextStyle(
          color: Color(0xFFF5EFF7),
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        shape: StadiumBorder(),
        elevation: 3,
        insetPadding: EdgeInsets.only(left: 32, right: 32, bottom: 96),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(styles.radiusMedium)),
        ),
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
        contentTextStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontSize: 14,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SlidePageTransitionsBuilder(),
          TargetPlatform.iOS: SlidePageTransitionsBuilder(),
          TargetPlatform.windows: SlidePageTransitionsBuilder(),
          TargetPlatform.linux: SlidePageTransitionsBuilder(),
          TargetPlatform.macOS: SlidePageTransitionsBuilder(),
        },
      ),
      useMaterial3: true,
    );
  }
}
