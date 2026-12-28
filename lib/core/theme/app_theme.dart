import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/app_settings.dart';
import '../constants/app_theme_presets.dart';

/// Builds centralized Material 3 ThemeData from [AppSettings] so a single
/// settings change updates AppBar, StatusBar, font family, and typography
/// across the entire application.
abstract final class AppThemeBuilder {
  static ThemeData build(AppSettings settings) {
    final brightness = settings.isDarkMode ? Brightness.dark : Brightness.light;
    final primaryColor = AppThemePresets.colorById(settings.appColorId).color;
    final fontFamily = AppThemePresets.fontById(settings.fontId).fontFamily;
    final scale = AppThemePresets.fontSizeById(settings.fontSizeId).scaleFactor;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      primary: primaryColor,
      brightness: brightness,
    );

    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor:
          settings.isDarkMode ? const Color(0xFF121216) : const Color(0xFFF6F6F9),
    );

    final scaledTextTheme = _scaleTextTheme(baseTheme.textTheme, scale);

    final statusBarColor = _darken(primaryColor, 0.14);

    return baseTheme.copyWith(
      textTheme: scaledTextTheme,
      primaryTextTheme: _scaleTextTheme(baseTheme.primaryTextTheme, scale),
      appBarTheme: AppBarTheme(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 2,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: statusBarColor,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: scaledTextTheme.titleLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontFamily: fontFamily,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primaryColor;
          return null;
        }),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primaryColor;
          return null;
        }),
      ),
    );
  }

  static TextTheme _scaleTextTheme(TextTheme theme, double scale) {
    TextStyle? scaleStyle(TextStyle? style) {
      if (style == null || style.fontSize == null) return style;
      return style.copyWith(fontSize: style.fontSize! * scale);
    }

    return theme.copyWith(
      displayLarge: scaleStyle(theme.displayLarge),
      displayMedium: scaleStyle(theme.displayMedium),
      displaySmall: scaleStyle(theme.displaySmall),
      headlineLarge: scaleStyle(theme.headlineLarge),
      headlineMedium: scaleStyle(theme.headlineMedium),
      headlineSmall: scaleStyle(theme.headlineSmall),
      titleLarge: scaleStyle(theme.titleLarge),
      titleMedium: scaleStyle(theme.titleMedium),
      titleSmall: scaleStyle(theme.titleSmall),
      bodyLarge: scaleStyle(theme.bodyLarge),
      bodyMedium: scaleStyle(theme.bodyMedium),
      bodySmall: scaleStyle(theme.bodySmall),
      labelLarge: scaleStyle(theme.labelLarge),
      labelMedium: scaleStyle(theme.labelMedium),
      labelSmall: scaleStyle(theme.labelSmall),
    );
  }

  static Color _darken(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    final darker = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
    return darker.toColor();
  }
}
