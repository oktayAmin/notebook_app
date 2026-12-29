import 'package:flutter/material.dart';

import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'models/ai_config.dart';
import 'models/app_settings.dart';
import 'screens/lock_screen.dart';
import 'screens/notes_home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/ai_agent_service.dart';
import 'services/ai_settings_storage.dart';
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
    this.aiSettingsStorage,
    this.lockService,
    this.backupService,
    this.aiAgentService,
    this.splashDuration = const Duration(milliseconds: 1600),
  });

  final NoteStorage? storage;
  final SettingsStorage? settingsStorage;
  final AiSettingsStorage? aiSettingsStorage;
  final AppLockService? lockService;
  final BackupService? backupService;
  final AiAgentService? aiAgentService;
  final Duration splashDuration;

  @override
  State<NotebookApp> createState() => _NotebookAppState();
}

class _NotebookAppState extends State<NotebookApp> {
  late final NoteStorage _storage;
  late final SettingsStorage _settingsStorage;
  late final AiSettingsStorage _aiSettingsStorage;
  late final AppLockService _lockService;
  late final BackupService _backupService;
  late final AiAgentService _aiAgentService;

  AppSettings _settings = const AppSettings();
  final ValueNotifier<AiSettings> _aiSettingsNotifier =
      ValueNotifier(const AiSettings());
  bool _lockEnabled = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _storage = widget.storage ?? NoteStorage();
    _settingsStorage = widget.settingsStorage ?? SettingsStorage();
    _aiSettingsStorage = widget.aiSettingsStorage ?? AiSettingsStorage();
    _lockService = widget.lockService ?? AppLockService();
    _backupService = widget.backupService ?? BackupService();
    _aiAgentService = widget.aiAgentService ?? AiAgentService();
    _loadInitialState();
  }

  @override
  void dispose() {
    _aiSettingsNotifier.dispose();
    super.dispose();
  }

  Future<void> _loadInitialState() async {
    final loadedSettings = await _settingsStorage.loadSettings();
    final loadedAi = await _aiSettingsStorage.load();
    final lockState = await _lockService.loadState();
    if (!mounted) return;
    _aiSettingsNotifier.value = loadedAi;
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

  Future<void> _updateAiSettings(AiSettings updated) async {
    _aiSettingsNotifier.value = updated;
    await _aiSettingsStorage.save(updated);
  }

  @override
  Widget build(BuildContext context) {
    final homeScreen = NotesHomeScreen(
      storage: _storage,
      settings: _settings,
      onSettingsChanged: _updateSettings,
      aiSettingsListenable: _aiSettingsNotifier,
      onAiSettingsChanged: _updateAiSettings,
      lockService: _lockService,
      backupService: _backupService,
      aiAgentService: _aiAgentService,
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
