import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/ai_config.dart';

/// Persists [AiSettings] (API keys, models, endpoints, active provider).
class AiSettingsStorage {
  AiSettingsStorage([this._prefs]);

  static const String _aiKey = 'notebook_ai_settings_v1';
  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<AiSettings> load() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_aiKey);
    if (raw == null || raw.isEmpty) {
      return const AiSettings();
    }
    try {
      return AiSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AiSettings();
    }
  }

  Future<void> save(AiSettings settings) async {
    final prefs = await _getPrefs();
    await prefs.setString(_aiKey, jsonEncode(settings.toJson()));
  }
}
