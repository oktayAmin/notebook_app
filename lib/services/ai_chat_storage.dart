import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/ai_chat_session.dart';

/// Persists AI chat sessions locally in SharedPreferences.
class AiChatStorage {
  AiChatStorage([this._prefs]);

  static const String _sessionsKey = 'notebook_ai_chat_sessions_v1';
  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<List<AiChatSession>> loadSessions() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_sessionsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final list = decoded
          .map((e) => AiChatSession.fromJson(e as Map<String, dynamic>))
          .toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSessions(List<AiChatSession> sessions) async {
    final prefs = await _getPrefs();
    await prefs.setString(
      _sessionsKey,
      jsonEncode(sessions.map((s) => s.toJson()).toList()),
    );
  }
}
