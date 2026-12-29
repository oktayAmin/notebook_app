import 'package:flutter/material.dart';

import '../core/constants/app_theme_presets.dart';
import 'note_block.dart';

/// Represents a single note in the notebook app, composed of ordered
/// Gutenberg-style [NoteBlock] items while preserving legacy fields for compatibility.
class Note {
  const Note({
    required this.id,
    required this.title,
    this.content = '',
    required this.createdAt,
    required this.updatedAt,
    this.isPinned = false,
    this.colorIndex,
    this.imagePaths = const [],
    this.blocks = const [],
    this.category = 'شخصی',
    this.tags = const [],
  });

  final String id;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPinned;
  final int? colorIndex;
  final List<String> imagePaths;
  final List<NoteBlock> blocks;
  final String category;
  final List<String> tags;

  /// Effective blocks: uses [blocks] if present, or migrates legacy [content]/[imagePaths].
  List<NoteBlock> get effectiveBlocks {
    if (blocks.isNotEmpty) return blocks;
    final migrated = <NoteBlock>[];
    if (content.trim().isNotEmpty) {
      migrated.add(
        NoteBlock(
          id: '${id}_p0',
          type: NoteBlockType.paragraph,
          text: content,
        ),
      );
    }
    for (var i = 0; i < imagePaths.length; i++) {
      migrated.add(
        NoteBlock(
          id: '${id}_img_$i',
          type: NoteBlockType.image,
          imagePath: imagePaths[i],
        ),
      );
    }
    return migrated;
  }

  /// Plain-text preview across all text/checklist/heading/quote blocks.
  String get previewText {
    final activeBlocks = effectiveBlocks;
    if (activeBlocks.isEmpty) return content;
    final lines = <String>[];
    for (final b in activeBlocks) {
      if (b.type == NoteBlockType.divider || b.type == NoteBlockType.image) {
        continue;
      }
      final trimmed = b.text.trim();
      if (trimmed.isEmpty) continue;
      if (b.type == NoteBlockType.checklist) {
        lines.add('${b.isChecked ? "☑" : "☐"} $trimmed');
      } else {
        lines.add(trimmed);
      }
    }
    return lines.join('\n');
  }

  /// All image paths from image blocks (plus any legacy imagePaths).
  List<String> get allImagePaths {
    if (blocks.isEmpty) return imagePaths;
    return blocks
        .where((b) => b.type == NoteBlockType.image && b.imagePath != null)
        .map((b) => b.imagePath!)
        .toList();
  }

  ({int done, int total}) get checklistStats {
    final items =
        effectiveBlocks.where((b) => b.type == NoteBlockType.checklist);
    final total = items.length;
    final done = items.where((b) => b.isChecked).length;
    return (done: done, total: total);
  }

  String toShareableText() {
    final buffer = StringBuffer();
    if (title.trim().isNotEmpty) {
      buffer.writeln(title.trim());
      buffer.writeln();
    }
    for (final b in effectiveBlocks) {
      switch (b.type) {
        case NoteBlockType.heading:
          if (b.text.trim().isNotEmpty) buffer.writeln('## ${b.text.trim()}');
        case NoteBlockType.paragraph:
          if (b.text.trim().isNotEmpty) buffer.writeln(b.text.trim());
        case NoteBlockType.checklist:
          if (b.text.trim().isNotEmpty) {
            buffer.writeln('${b.isChecked ? "[✓]" : "[ ]"} ${b.text.trim()}');
          }
        case NoteBlockType.quote:
          if (b.text.trim().isNotEmpty) buffer.writeln('«${b.text.trim()}»');
        case NoteBlockType.divider:
          buffer.writeln('---');
        case NoteBlockType.image:
          if (b.text.trim().isNotEmpty) buffer.writeln('[تصویر: ${b.text.trim()}]');
      }
    }
    return buffer.toString().trim();
  }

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
    bool clearColorIndex = false,
    List<String>? imagePaths,
    List<NoteBlock>? blocks,
    String? category,
    List<String>? tags,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPinned: isPinned ?? this.isPinned,
      colorIndex: clearColorIndex ? null : (colorIndex ?? this.colorIndex),
      imagePaths: imagePaths ?? this.imagePaths,
      blocks: blocks ?? this.blocks,
      category: category ?? this.category,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': previewText,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isPinned': isPinned,
      'colorIndex': colorIndex,
      'imagePaths': allImagePaths,
      'blocks': effectiveBlocks.map((b) => b.toJson()).toList(),
      'category': category,
      'tags': tags,
    };
  }

  factory Note.fromJson(Map<String, dynamic> json) {
    final rawImages = json['imagePaths'] as List<dynamic>?;
    final rawBlocks = json['blocks'] as List<dynamic>?;
    final rawTags = json['tags'] as List<dynamic>?;
    return Note(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? '',
      content: (json['content'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      isPinned: (json['isPinned'] as bool?) ?? false,
      colorIndex: json['colorIndex'] as int?,
      imagePaths: rawImages?.map((e) => e.toString()).toList() ?? const [],
      blocks: rawBlocks
              ?.map((b) => NoteBlock.fromJson(b as Map<String, dynamic>))
              .toList() ??
          const [],
      category: (json['category'] as String?) ?? 'شخصی',
      tags: rawTags?.map((e) => e.toString()).toList() ?? const [],
    );
  }
}
