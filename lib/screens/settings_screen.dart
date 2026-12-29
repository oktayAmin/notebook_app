import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_strings.dart';
import '../core/constants/app_theme_presets.dart';
import '../models/ai_config.dart';
import '../models/app_settings.dart';
import '../models/note.dart';
import '../services/app_lock_service.dart';
import '../services/backup_service.dart';
import '../widgets/security_dialogs.dart';
import '../widgets/settings_dialogs.dart';
import '../widgets/settings_section.dart';
import 'ai_settings_screen.dart';

/// Settings screen for typography, theme colors, list/card backgrounds,
/// AI API providers, display/save behavior, password lock, and backup/restore/cloud.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
    required this.aiSettingsListenable,
    required this.onAiSettingsChanged,
    required this.notes,
    required this.onBackupRestored,
    required this.lockService,
    required this.backupService,
  });

  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;
  final ValueListenable<AiSettings> aiSettingsListenable;
  final ValueChanged<AiSettings> onAiSettingsChanged;
  final List<Note> notes;
  final Future<void> Function(List<Note> notes, AppSettings? settings)
      onBackupRestored;
  final AppLockService lockService;
  final BackupService backupService;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppLockState _lockState = const AppLockState();

  @override
  void initState() {
    super.initState();
    _loadLockState();
  }

  Future<void> _loadLockState() async {
    final state = await widget.lockService.loadState();
    if (!mounted) return;
    setState(() => _lockState = state);
  }

  Future<void> _pickFontFamily(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => RadioOptionDialog<String>(
        title: AppStrings.fontFamilyTitle,
        icon: Icons.font_download_rounded,
        selectedValue: widget.settings.fontId,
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

    if (selected != null && selected != widget.settings.fontId) {
      widget.onSettingsChanged(widget.settings.copyWith(fontId: selected));
    }
  }

  Future<void> _pickFontSize(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => RadioOptionDialog<String>(
        title: AppStrings.fontSizeTitle,
        icon: Icons.format_size_rounded,
        selectedValue: widget.settings.fontSizeId,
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

    if (selected != null && selected != widget.settings.fontSizeId) {
      widget.onSettingsChanged(widget.settings.copyWith(fontSizeId: selected));
    }
  }

  Future<void> _pickAppColor(BuildContext context) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => ColorSwatchDialog<String>(
        title: AppStrings.appThemeColorTitle,
        icon: Icons.color_lens_rounded,
        selectedValue: widget.settings.appColorId,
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

    if (selected != null && selected != widget.settings.appColorId) {
      widget.onSettingsChanged(widget.settings.copyWith(appColorId: selected));
    }
  }

  Future<void> _pickListBackground(BuildContext context) async {
    final brightness = Theme.of(context).brightness;
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => ColorSwatchDialog<String>(
        title: AppStrings.listBackgroundColorTitle,
        icon: Icons.wallpaper_rounded,
        selectedValue: widget.settings.listBgId,
        options: AppThemePresets.listBackgrounds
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

    if (selected != null && selected != widget.settings.listBgId) {
      widget.onSettingsChanged(widget.settings.copyWith(listBgId: selected));
    }
  }

  Future<void> _pickNoteBackground(BuildContext context) async {
    final brightness = Theme.of(context).brightness;
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => ColorSwatchDialog<String>(
        title: AppStrings.noteBackgroundColorTitle,
        icon: Icons.style_rounded,
        selectedValue: widget.settings.noteBgId,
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

    if (selected != null && selected != widget.settings.noteBgId) {
      widget.onSettingsChanged(widget.settings.copyWith(noteBgId: selected));
    }
  }

  Future<void> _toggleAppLock(bool enable) async {
    if (enable) {
      final code = await SetupLockDialog.show(
        context,
        lockService: widget.lockService,
      );
      if (code != null && mounted) {
        await _loadLockState();
        if (mounted) {
          await RecoveryCodeDialog.show(context, code);
        }
      }
    } else {
      await widget.lockService.disableLock();
      await _loadLockState();
    }
  }

  Future<void> _exportBackup() async {
    await widget.backupService.shareBackup(
      notes: widget.notes,
      settings: widget.settings,
    );
  }

  Future<void> _uploadToCloud() async {
    await widget.backupService.shareBackup(
      notes: widget.notes,
      settings: widget.settings,
      subject: 'پشتیبان ابری فارسی نوت (Google Drive)',
    );
  }

  Future<void> _restoreBackup() async {
    try {
      final payload = await widget.backupService.pickAndRestoreBackup();
      if (payload == null) return;
      await widget.onBackupRestored(payload.notes, payload.settings);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${AppStrings.restoreSuccessPrefix}${payload.notes.length}',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.restoreInvalidFileError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final activeFont = AppThemePresets.fontById(widget.settings.fontId);
    final activeFontSize =
        AppThemePresets.fontSizeById(widget.settings.fontSizeId);
    final activeAppColor = AppThemePresets.colorById(widget.settings.appColorId);
    final activeListBg = AppThemePresets.listBgById(widget.settings.listBgId);
    final activeNoteBg = AppThemePresets.noteBgById(widget.settings.noteBgId);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(AppStrings.settingsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: AppStrings.backAndSaveTooltip,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: ListView(
        children: [
          const SettingsSectionHeader(title: AppStrings.aiSectionTitle),
          ValueListenableBuilder<AiSettings>(
            valueListenable: widget.aiSettingsListenable,
            builder: (context, aiSettings, _) {
              return ListTile(
                leading: const Icon(Icons.auto_awesome_rounded),
                title: const Text(AppStrings.aiSettingsTitle),
                subtitle: Text(
                  '${aiSettings.activeConfig.displayName} • ${AppStrings.aiSettingsSubtitle}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AiSettingsScreen(
                        aiSettingsListenable: widget.aiSettingsListenable,
                        onAiSettingsChanged: widget.onAiSettingsChanged,
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const Divider(height: 1),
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
            title: AppStrings.listBackgroundColorTitle,
            subtitle: activeListBg.label,
            color: activeListBg.resolve(brightness),
            onTap: () => _pickListBackground(context),
          ),
          SettingsColorTile(
            title: AppStrings.noteBackgroundColorTitle,
            subtitle: activeNoteBg.label,
            color: activeNoteBg.resolve(brightness),
            onTap: () => _pickNoteBackground(context),
          ),
          SwitchListTile(
            title: const Text(AppStrings.darkModeTitle),
            value: widget.settings.isDarkMode,
            onChanged: (val) => widget.onSettingsChanged(
              widget.settings.copyWith(isDarkMode: val),
            ),
          ),
          const Divider(height: 1),
          const SettingsSectionHeader(title: AppStrings.displayAndSaveSection),
          CheckboxListTile(
            title: const Text(AppStrings.confirmBeforeSaveTitle),
            value: widget.settings.confirmBeforeSave,
            onChanged: (val) => widget.onSettingsChanged(
              widget.settings.copyWith(confirmBeforeSave: val ?? false),
            ),
          ),
          CheckboxListTile(
            title: const Text(AppStrings.showDateTimeTitle),
            value: widget.settings.showDateTime,
            onChanged: (val) => widget.onSettingsChanged(
              widget.settings.copyWith(showDateTime: val ?? true),
            ),
          ),
          CheckboxListTile(
            title: const Text(AppStrings.showTitleInListTitle),
            value: widget.settings.showTitleInList,
            onChanged: (val) => widget.onSettingsChanged(
              widget.settings.copyWith(showTitleInList: val ?? true),
            ),
          ),
          CheckboxListTile(
            title: const Text(AppStrings.showTitleCharCountTitle),
            value: widget.settings.showTitleCharCount,
            onChanged: (val) => widget.onSettingsChanged(
              widget.settings.copyWith(showTitleCharCount: val ?? false),
            ),
          ),
          const Divider(height: 1),
          const SettingsSectionHeader(title: AppStrings.securitySection),
          SwitchListTile(
            title: const Text(AppStrings.appLockTitle),
            subtitle: Text(
              _lockState.isEnabled
                  ? AppStrings.appLockEnabledSubtitle
                  : AppStrings.appLockDisabledSubtitle,
            ),
            value: _lockState.isEnabled,
            onChanged: _toggleAppLock,
          ),
          if (_lockState.isEnabled && _lockState.recoveryCode.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.vpn_key_rounded),
              title: const Text(AppStrings.viewRecoveryCodeTitle),
              onTap: () =>
                  RecoveryCodeDialog.show(context, _lockState.recoveryCode),
            ),
          const Divider(height: 1),
          const SettingsSectionHeader(title: AppStrings.backupSection),
          ListTile(
            leading: const Icon(Icons.upload_file_rounded),
            title: const Text(AppStrings.exportBackupTitle),
            subtitle: const Text(AppStrings.exportBackupSubtitle),
            onTap: _exportBackup,
          ),
          ListTile(
            leading: const Icon(Icons.restore_page_rounded),
            title: const Text(AppStrings.restoreBackupTitle),
            subtitle: const Text(AppStrings.restoreBackupSubtitle),
            onTap: _restoreBackup,
          ),
          ListTile(
            leading: const Icon(Icons.cloud_upload_rounded),
            title: const Text(AppStrings.googleCloudBackupTitle),
            subtitle: const Text(AppStrings.googleCloudBackupSubtitle),
            onTap: _uploadToCloud,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
