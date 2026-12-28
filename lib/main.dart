import 'package:flutter/material.dart';

import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'models/app_settings.dart';
import 'screens/notes_home_screen.dart';
import 'services/note_storage.dart';
import 'services/settings_storage.dart';

void main() {
  runApp(const NotebookApp());
}

class NotebookApp extends StatefulWidget {
  const NotebookApp({
    super.key,
    this.storage,
    this.settingsStorage,
  });

  final NoteStorage? storage;
  final SettingsStorage? settingsStorage;

  @override
  State<NotebookApp> createState() => _NotebookAppState();
}

class _NotebookAppState extends State<NotebookApp> {
  late final NoteStorage _storage;
  late final SettingsStorage _settingsStorage;
  AppSettings _settings = const AppSettings();

  @override
  void initState() {
    super.initState();
    _storage = widget.storage ?? NoteStorage();
    _settingsStorage = widget.settingsStorage ?? SettingsStorage();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final loaded = await _settingsStorage.loadSettings();
    if (!mounted) return;
    setState(() => _settings = loaded);
  }

  Future<void> _updateSettings(AppSettings updated) async {
    setState(() => _settings = updated);
    await _settingsStorage.saveSettings(updated);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppThemeBuilder.build(_settings),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: NotesHomeScreen(
        storage: _storage,
        settings: _settings,
        onSettingsChanged: _updateSettings,
      ),
    );
  }
}
