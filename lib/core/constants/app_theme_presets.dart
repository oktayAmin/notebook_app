import 'package:flutter/material.dart';

/// Named primary color option for the AppBar, StatusBar, and accents.
class AppColorPreset {
  const AppColorPreset({
    required this.id,
    required this.label,
    required this.color,
  });

  final String id;
  final String label;
  final Color color;
}

/// Named background color option for notes and editor canvas.
class NoteBgPreset {
  const NoteBgPreset({
    required this.id,
    required this.label,
    required this.lightColor,
    required this.darkColor,
  });

  final String id;
  final String label;
  final Color lightColor;
  final Color darkColor;

  Color resolve(Brightness brightness) =>
      brightness == Brightness.dark ? darkColor : lightColor;
}

/// Named font family option bundled in assets/fonts.
class FontPreset {
  const FontPreset({
    required this.id,
    required this.label,
    required this.fontFamily,
  });

  final String id;
  final String label;
  final String fontFamily;
}

/// Named font size scale preset.
class FontSizePreset {
  const FontSizePreset({
    required this.id,
    required this.label,
    required this.scaleFactor,
  });

  final String id;
  final String label;
  final double scaleFactor;
}

/// Centralized design tokens and presets.
abstract final class AppThemePresets {
  static const double cardRadius = 12;
  static const double pagePadding = 16;
  static const double cardSpacing = 10;

  static const List<String> noteCategories = [
    'شخصی',
    'کاری',
    'ایده‌ها',
    'خرید',
  ];

  static const List<AppColorPreset> appColors = [
    AppColorPreset(id: 'violet', label: 'بنفش مدرن', color: Color(0xFF6C5CE7)),
    AppColorPreset(id: 'blue', label: 'آبی', color: Color(0xFF0288D1)),
    AppColorPreset(id: 'purple', label: 'یاسی تیره', color: Color(0xFF8E44AD)),
    AppColorPreset(id: 'red', label: 'قرمز', color: Color(0xFFE53935)),
    AppColorPreset(id: 'pink', label: 'صورتی', color: Color(0xFFEC407A)),
    AppColorPreset(id: 'orange', label: 'نارنجی', color: Color(0xFFFB8C00)),
    AppColorPreset(id: 'green', label: 'سبز', color: Color(0xFF00891A)),
    AppColorPreset(id: 'teal', label: 'سبزآبی', color: Color(0xFF00897B)),
  ];

  static const List<NoteBgPreset> noteBackgrounds = [
    NoteBgPreset(
      id: 'lavender',
      label: 'یاسی روشن',
      lightColor: Color(0xFFEDE7F6),
      darkColor: Color(0xFF2B1E33),
    ),
    NoteBgPreset(
      id: 'rose',
      label: 'هلویی / صورتی',
      lightColor: Color(0xFFFCE8E6),
      darkColor: Color(0xFF331C24),
    ),
    NoteBgPreset(
      id: 'cream',
      label: 'زرد پاستلی',
      lightColor: Color(0xFFFFF8D6),
      darkColor: Color(0xFF332B1A),
    ),
    NoteBgPreset(
      id: 'sky',
      label: 'آبی پاستلی',
      lightColor: Color(0xFFE3F2FD),
      darkColor: Color(0xFF1A2938),
    ),
    NoteBgPreset(
      id: 'mint',
      label: 'سبز نعنایی',
      lightColor: Color(0xFFE8F5E9),
      darkColor: Color(0xFF1B2E22),
    ),
    NoteBgPreset(
      id: 'white',
      label: 'سفید',
      lightColor: Color(0xFFFFFFFF),
      darkColor: Color(0xFF1E1E24),
    ),
  ];

  static const List<NoteBgPreset> listBackgrounds = [
    NoteBgPreset(
      id: 'soft_gray',
      label: 'خاکستری روشن',
      lightColor: Color(0xFFF2F4F7),
      darkColor: Color(0xFF121216),
    ),
    NoteBgPreset(
      id: 'warm_paper',
      label: 'کاغذی گرم',
      lightColor: Color(0xFFF9F5EC),
      darkColor: Color(0xFF1B1914),
    ),
    NoteBgPreset(
      id: 'cool_blue',
      label: 'آبی یخی',
      lightColor: Color(0xFFEDF4FB),
      darkColor: Color(0xFF111821),
    ),
    NoteBgPreset(
      id: 'soft_mint',
      label: 'سبز ملایم',
      lightColor: Color(0xFFEEF7F1),
      darkColor: Color(0xFF111C16),
    ),
    NoteBgPreset(
      id: 'soft_rose',
      label: 'صورتی روشن',
      lightColor: Color(0xFFFDF0F4),
      darkColor: Color(0xFF1E1318),
    ),
    NoteBgPreset(
      id: 'pure_white',
      label: 'سفید',
      lightColor: Color(0xFFFFFFFF),
      darkColor: Color(0xFF0E0E11),
    ),
  ];

  static const List<FontPreset> fonts = [
    FontPreset(id: 'vazirmatn', label: 'وزیرمتن', fontFamily: 'Vazirmatn'),
    FontPreset(id: 'sahel', label: 'ساحل', fontFamily: 'Sahel'),
    FontPreset(id: 'shabnam', label: 'شبنم', fontFamily: 'Shabnam'),
    FontPreset(id: 'samim', label: 'صمیم', fontFamily: 'Samim'),
    FontPreset(id: 'nahid', label: 'ناهید', fontFamily: 'Nahid'),
  ];

  static const List<FontSizePreset> fontSizes = [
    FontSizePreset(id: 'small', label: 'کوچک', scaleFactor: 0.85),
    FontSizePreset(id: 'medium', label: 'متوسط', scaleFactor: 1.0),
    FontSizePreset(id: 'large', label: 'بزرگ', scaleFactor: 1.15),
    FontSizePreset(id: 'xlarge', label: 'بیش از اندازه بزرگ', scaleFactor: 1.3),
  ];

  static AppColorPreset colorById(String id) {
    return appColors.firstWhere(
      (c) => c.id == id,
      orElse: () => appColors.first,
    );
  }

  static NoteBgPreset listBgById(String id) {
    return listBackgrounds.firstWhere(
      (b) => b.id == id,
      orElse: () => listBackgrounds.first,
    );
  }

  static NoteBgPreset noteBgById(String id) {
    return noteBackgrounds.firstWhere(
      (b) => b.id == id,
      orElse: () => noteBackgrounds.first,
    );
  }

  static FontPreset fontById(String id) {
    return fonts.firstWhere(
      (f) => f.id == id,
      orElse: () => fonts.first,
    );
  }

  static FontSizePreset fontSizeById(String id) {
    return fontSizes.firstWhere(
      (s) => s.id == id,
      orElse: () => fontSizes[1],
    );
  }
}
