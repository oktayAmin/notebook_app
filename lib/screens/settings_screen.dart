import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/constants/app_theme_presets.dart';
import '../models/app_settings.dart';
import '../widgets/settings_dialogs.dart';
import '../widgets/settings_section.dart';

/// Settings screen for typography, theme colors, note background,
/// and display/save behavior.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;

  Future<void> _pickFontFamily(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => RadioOptionDialog<String>(
        title: AppStrings.fontFamilyTitle,
        selectedValue: settings.fontId,
        options: AppThemePresets.fonts
            .map(
              (f) => SelectableOption<String>(
                value: f.id,
                label: f.label,
                fontFamily: f.fontFamily,
              ),
            )
            .toList(),
      ),
    );

    if (selected != null && selected != settings.fontId) {
      onSettingsChanged(settings.copyWith(fontId: selected));
    }
  }

  Future<void> _pickFontSize(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => RadioOptionDialog<String>(
        title: AppStrings.fontSizeTitle,
        selectedValue: settings.fontSizeId,
        options: AppThemePresets.fontSizes
            .map(
              (s) => SelectableOption<String>(
                value: s.id,
                label: s.label,
              ),
            )
            .toList(),
      ),
    );

    if (selected != null && selected != settings.fontSizeId) {
      onSettingsChanged(settings.copyWith(fontSizeId: selected));
    }
  }

  Future<void> _pickAppColor(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => ColorSwatchDialog<String>(
        title: AppStrings.appThemeColorTitle,
        selectedValue: settings.appColorId,
        options: AppThemePresets.appColors
            .map(
              (c) => ColorSwatchOption<String>(
                value: c.id,
                label: c.label,
                color: c.color,
              ),
            )
            .toList(),
      ),
    );

    if (selected != null && selected != settings.appColorId) {
      onSettingsChanged(settings.copyWith(appColorId: selected));
    }
  }

  Future<void> _pickNoteBackground(BuildContext context) async {
    final brightness = Theme.of(context).brightness;
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => ColorSwatchDialog<String>(
        title: AppStrings.noteBackgroundColorTitle,
        selectedValue: settings.noteBgId,
        options: AppThemePresets.noteBackgrounds
            .map(
              (bg) => ColorSwatchOption<String>(
                value: bg.id,
                label: bg.label,
                color: bg.resolve(brightness),
              ),
            )
            .toList(),
      ),
    );

    if (selected != null && selected != settings.noteBgId) {
      onSettingsChanged(settings.copyWith(noteBgId: selected));
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final activeFont = AppThemePresets.fontById(settings.fontId);
    final activeFontSize = AppThemePresets.fontSizeById(settings.fontSizeId);
    final activeAppColor = AppThemePresets.colorById(settings.appColorId);
    final activeNoteBg = AppThemePresets.noteBgById(settings.noteBgId);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.settingsTitle),
      ),
      body: ListView(
        children: [
          const SettingsSectionHeader(title: AppStrings.fontSettingsSection),
          ListTile(
            title: const Text(AppStrings.fontFamilyTitle),
            subtitle: Text(activeFont.label),
            onTap: () => _pickFontFamily(context),
          ),
          ListTile(
            title: const Text(AppStrings.fontSizeTitle),
            subtitle: Text(activeFontSize.label),
            onTap: () => _pickFontSize(context),
          ),
          const Divider(height: 1),
          const SettingsSectionHeader(
            title: AppStrings.backgroundSettingsSection,
          ),
          SettingsColorTile(
            title: AppStrings.appThemeColorTitle,
            subtitle: activeAppColor.label,
            color: activeAppColor.color,
            onTap: () => _pickAppColor(context),
          ),
          SettingsColorTile(
            title: AppStrings.noteBackgroundColorTitle,
            subtitle: activeNoteBg.label,
            color: activeNoteBg.resolve(brightness),
            onTap: () => _pickNoteBackground(context),
          ),
          SwitchListTile(
            title: const Text(AppStrings.darkModeTitle),
            value: settings.isDarkMode,
            onChanged: (val) =>
                onSettingsChanged(settings.copyWith(isDarkMode: val)),
          ),
          const Divider(height: 1),
          const SettingsSectionHeader(title: AppStrings.displayAndSaveSection),
          CheckboxListTile(
            title: const Text(AppStrings.confirmBeforeSaveTitle),
            value: settings.confirmBeforeSave,
            onChanged: (val) => onSettingsChanged(
              settings.copyWith(confirmBeforeSave: val ?? false),
            ),
          ),
          CheckboxListTile(
            title: const Text(AppStrings.showDateTimeTitle),
            value: settings.showDateTime,
            onChanged: (val) => onSettingsChanged(
              settings.copyWith(showDateTime: val ?? true),
            ),
          ),
          CheckboxListTile(
            title: const Text(AppStrings.showTitleInListTitle),
            value: settings.showTitleInList,
            onChanged: (val) => onSettingsChanged(
              settings.copyWith(showTitleInList: val ?? true),
            ),
          ),
          CheckboxListTile(
            title: const Text(AppStrings.showTitleCharCountTitle),
            value: settings.showTitleCharCount,
            onChanged: (val) => onSettingsChanged(
              settings.copyWith(showTitleCharCount: val ?? false),
            ),
          ),
        ],
      ),
    );
  }
}
