import 'package:flutter/material.dart';

import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'models/app_settings.dart';
import 'screens/lock_screen.dart';
import 'screens/notes_home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/app_lock_service.dart';
import 'services/backup_service.dart';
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
    this.lockService,
    this.backupService,
    this.splashDuration = const Duration(milliseconds: 1600),
  });

  final NoteStorage? storage;
  final SettingsStorage? settingsStorage;
  final AppLockService? lockService;
  final BackupService? backupService;
  final Duration splashDuration;

  @override
  State<NotebookApp> createState() => _NotebookAppState();
}

class _NotebookAppState extends State<NotebookApp> {
  late final NoteStorage _storage;
  late final SettingsStorage _settingsStorage;
  late final AppLockService _lockService;
  late final BackupService _backupService;
  AppSettings _settings = const AppSettings();
  bool _lockEnabled = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _storage = widget.storage ?? NoteStorage();
    _settingsStorage = widget.settingsStorage ?? SettingsStorage();
    _lockService = widget.lockService ?? AppLockService();
    _backupService = widget.backupService ?? BackupService();
    _loadInitialState();
  }

  Future<void> _loadInitialState() async {
    final loadedSettings = await _settingsStorage.loadSettings();
    final lockState = await _lockService.loadState();
    if (!mounted) return;
    setState(() {
      _settings = loadedSettings;
      _lockEnabled = lockState.isEnabled;
      _initialized = true;
    });
  }

  Future<void> _updateSettings(AppSettings updated) async {
    setState(() => _settings = updated);
    await _settingsStorage.saveSettings(updated);
  }

  @override
  Widget build(BuildContext context) {
    final homeScreen = NotesHomeScreen(
      storage: _storage,
      settings: _settings,
      onSettingsChanged: _updateSettings,
      lockService: _lockService,
      backupService: _backupService,
    );

    final startAfterSplash = _lockEnabled
        ? LockScreen(
            lockService: _lockService,
            nextScreen: homeScreen,
          )
        : homeScreen;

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
      home: _initialized
          ? SplashScreen(
              duration: widget.splashDuration,
              nextScreen: startAfterSplash,
            )
          : const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
    );
  }
}
