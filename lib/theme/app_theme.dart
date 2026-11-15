import 'package:flutter/material.dart';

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
  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      brightness: Brightness.dark,
      seedColor: const Color(0xFFB39DDB), // Muted purple accent
      surface: const Color(0xFF1C1920), // Slightly lighter surface for blocks
    );

    const styles = AppStyles();

    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF110E15), // Deep dark background
      colorScheme: colorScheme,
      extensions: const [styles],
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
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        hintStyle: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.3)),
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
        contentPadding: EdgeInsets.symmetric(horizontal: styles.spacingMedium, vertical: styles.spacingSmall),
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
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.surfaceContainerHighest,
        contentTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(styles.radiusSmall)),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        elevation: 6,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
      useMaterial3: true,
    );
  }
}
