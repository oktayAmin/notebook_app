import 'package:flutter/material.dart';

import '../core/constants/app_theme_presets.dart';

/// Represents a single note in the notebook app.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.isPinned = false,
    this.colorIndex,
  });

  final String id;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPinned;

  /// Optional per-note override index into [AppThemePresets.noteBackgrounds].
  /// When null, falls back to the global note background from settings.
  final int? colorIndex;

  Color resolveBackgroundColor({
    required Brightness brightness,
    required String defaultBgId,
  }) {
    final backgrounds = AppThemePresets.noteBackgrounds;
    if (colorIndex != null) {
      final safeIndex = colorIndex!.clamp(0, backgrounds.length - 1);
      return backgrounds[safeIndex].resolve(brightness);
    }
    return AppThemePresets.noteBgById(defaultBgId).resolve(brightness);
  }

  Note copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPinned,
    int? colorIndex,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPinned: isPinned ?? this.isPinned,
      colorIndex: colorIndex ?? this.colorIndex,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isPinned': isPinned,
      'colorIndex': colorIndex,
    };
  }

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? '',
      content: (json['content'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      isPinned: (json['isPinned'] as bool?) ?? false,
      colorIndex: json['colorIndex'] as int?,
    );
  }
}
