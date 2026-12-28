import 'package:flutter/material.dart';

/// Represents a single note in the notebook app.
class Note {
  const Note({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.isPinned = false,
    this.colorIndex = 0,
  });

  final String id;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPinned;
  final int colorIndex;

  /// Soft pastel palette for note cards (light mode) and subtle tinted variants.
  static const List<Color> lightColors = [
    Color(0xFFFFFFFF), // Default white
    Color(0xFFFFF8E1), // Warm cream / amber
    Color(0xFFE8F5E9), // Mint green
    Color(0xFFE3F2FD), // Sky blue
    Color(0xFFFCE4EC), // Soft rose
    Color(0xFFF3E5F5), // Lavender
  ];

  static const List<Color> darkColors = [
    Color(0xFF1E1E24), // Default dark
    Color(0xFF332B1A), // Warm dark amber
    Color(0xFF1B2E22), // Dark green
    Color(0xFF1A2938), // Dark blue
    Color(0xFF331C24), // Dark rose
    Color(0xFF2B1E33), // Dark lavender
  ];

  Color cardColor(Brightness brightness) {
    final palette = brightness == Brightness.dark ? darkColors : lightColors;
    final safeIndex = colorIndex.clamp(0, palette.length - 1);
    return palette[safeIndex];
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
      colorIndex: (json['colorIndex'] as int?) ?? 0,
    );
  }
}
