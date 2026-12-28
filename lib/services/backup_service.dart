import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_settings.dart';
import '../models/note.dart';

class BackupPayload {
  const BackupPayload({
    required this.notes,
    this.settings,
  });

  final List<Note> notes;
  final AppSettings? settings;
}

/// Handles exporting, restoring, and sharing (including Google Drive / Cloud)
/// full JSON backups of notes and settings.
class BackupService {
  String serializeBackup({
    required List<Note> notes,
    required AppSettings settings,
  }) {
    final payload = {
      'app': 'farsi_note',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': settings.toJson(),
      'notes': notes.map((n) => n.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  BackupPayload parseBackup(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final rawNotes = decoded['notes'] as List<dynamic>?;
    if (rawNotes == null) {
      throw const FormatException('Missing notes array in backup');
    }

    final notes = rawNotes
        .map((item) => Note.fromJson(item as Map<String, dynamic>))
        .toList();

    final rawSettings = decoded['settings'] as Map<String, dynamic>?;
    final settings =
        rawSettings != null ? AppSettings.fromJson(rawSettings) : null;

    return BackupPayload(notes: notes, settings: settings);
  }

  Future<File> writeBackupFile({
    required List<Note> notes,
    required AppSettings settings,
  }) async {
    final dir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/farsi_note_backup_$ts.json');
    final jsonContent = serializeBackup(notes: notes, settings: settings);
    return file.writeAsString(jsonContent, flush: true);
  }

  Future<void> shareBackup({
    required List<Note> notes,
    required AppSettings settings,
    String subject = 'پشتیبان فارسی نوت',
  }) async {
    final file = await writeBackupFile(notes: notes, settings: settings);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: subject,
      ),
    );
  }

  Future<BackupPayload?> pickAndRestoreBackup() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (files.isEmpty) return null;

    final path = files.single.path;
    if (path == null) return null;

    final content = await File(path).readAsString();
    return parseBackup(content);
  }
}
