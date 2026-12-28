import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLockState {
  const AppLockState({
    this.isEnabled = false,
    this.secretQuestion = '',
    this.recoveryCode = '',
  });

  final bool isEnabled;
  final String secretQuestion;
  final String recoveryCode;
}

/// Manages password lock, secret question, and offline master recovery code
/// using SHA-256 hashing persisted in SharedPreferences.
class AppLockService {
  AppLockService([this._prefs]);

  static const String _enabledKey = 'lock_enabled_v1';
  static const String _passwordHashKey = 'lock_pw_hash_v1';
  static const String _questionKey = 'lock_question_v1';
  static const String _answerHashKey = 'lock_answer_hash_v1';
  static const String _recoveryHashKey = 'lock_recovery_hash_v1';
  static const String _recoveryCodeKey = 'lock_recovery_code_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  String _hash(String value) {
    final bytes = utf8.encode(value.trim());
    return sha256.convert(bytes).toString();
  }

  String _normalizeCode(String code) {
    return code.replaceAll(RegExp(r'[\s\-]+'), '').toUpperCase();
  }

  String _generateRecoveryCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random.secure();
    String chunk(int len) =>
        List.generate(len, (_) => chars[rng.nextInt(chars.length)]).join();
    return 'FN-${chunk(4)}-${chunk(4)}-${chunk(4)}';
  }

  Future<AppLockState> loadState() async {
    final prefs = await _getPrefs();
    return AppLockState(
      isEnabled: prefs.getBool(_enabledKey) ?? false,
      secretQuestion: prefs.getString(_questionKey) ?? '',
      recoveryCode: prefs.getString(_recoveryCodeKey) ?? '',
    );
  }

  Future<String> enableLock({
    required String password,
    required String secretQuestion,
    required String secretAnswer,
  }) async {
    final prefs = await _getPrefs();
    final recoveryCode = _generateRecoveryCode();
    await prefs.setBool(_enabledKey, true);
    await prefs.setString(_passwordHashKey, _hash(password));
    await prefs.setString(_questionKey, secretQuestion.trim());
    await prefs.setString(
      _answerHashKey,
      _hash(secretAnswer.trim().toLowerCase()),
    );
    await prefs.setString(_recoveryHashKey, _hash(_normalizeCode(recoveryCode)));
    await prefs.setString(_recoveryCodeKey, recoveryCode);
    return recoveryCode;
  }

  Future<bool> verifyPassword(String input) async {
    final prefs = await _getPrefs();
    final stored = prefs.getString(_passwordHashKey);
    if (stored == null) return false;
    return stored == _hash(input);
  }

  Future<bool> verifySecretAnswer(String input) async {
    final prefs = await _getPrefs();
    final stored = prefs.getString(_answerHashKey);
    if (stored == null) return false;
    return stored == _hash(input.trim().toLowerCase());
  }

  Future<bool> verifyRecoveryCode(String input) async {
    final prefs = await _getPrefs();
    final stored = prefs.getString(_recoveryHashKey);
    if (stored == null) return false;
    return stored == _hash(_normalizeCode(input));
  }

  Future<void> updatePassword(String newPassword) async {
    final prefs = await _getPrefs();
    await prefs.setString(_passwordHashKey, _hash(newPassword));
  }

  Future<void> disableLock() async {
    final prefs = await _getPrefs();
    await prefs.setBool(_enabledKey, false);
    await prefs.remove(_passwordHashKey);
    await prefs.remove(_questionKey);
    await prefs.remove(_answerHashKey);
    await prefs.remove(_recoveryHashKey);
    await prefs.remove(_recoveryCodeKey);
  }
}
