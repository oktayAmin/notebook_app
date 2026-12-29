import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/utils/jalali_date.dart';
import '../models/ai_config.dart';
import '../models/note.dart';
import '../models/note_block.dart';

class AiChatMessage {
  const AiChatMessage({
    required this.isUser,
    required this.text,
    this.isError = false,
    this.appliedActions = const [],
  });

  final bool isUser;
  final String text;
  final bool isError;
  final List<String> appliedActions;
}

enum AiNoteActionType {
  createNote,
  updateNote,
  toggleChecklist,
  pinNote,
  deleteNote,
}

class AiNoteAction {
  const AiNoteAction({
    required this.type,
    this.noteId,
    this.title,
    this.category,
    this.appendText,
    this.itemText,
    this.isChecked,
    this.isPinned,
    this.blocks = const [],
  });

  final AiNoteActionType type;
  final String? noteId;
  final String? title;
  final String? category;
  final String? appendText;
  final String? itemText;
  final bool? isChecked;
  final bool? isPinned;
  final List<NoteBlock> blocks;

  factory AiNoteAction.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] as String?) ?? '';
    final type = switch (rawType) {
      'create_note' => AiNoteActionType.createNote,
      'update_note' => AiNoteActionType.updateNote,
      'toggle_checklist' => AiNoteActionType.toggleChecklist,
      'pin_note' => AiNoteActionType.pinNote,
      'delete_note' => AiNoteActionType.deleteNote,
      _ => AiNoteActionType.createNote,
    };

    final rawBlocks = json['blocks'] as List<dynamic>? ?? [];
    final parsedBlocks = <NoteBlock>[];
    for (var i = 0; i < rawBlocks.length; i++) {
      final b = rawBlocks[i] as Map<String, dynamic>;
      final bTypeName = (b['type'] as String?) ?? 'paragraph';
      final bType = NoteBlockType.values.firstWhere(
        (t) => t.name == bTypeName,
        orElse: () => NoteBlockType.paragraph,
      );
      parsedBlocks.add(
        NoteBlock(
          id: '${DateTime.now().microsecondsSinceEpoch}_ai_$i',
          type: bType,
          text: (b['text'] as String?) ?? '',
          isChecked: (b['isChecked'] as bool?) ?? false,
        ),
      );
    }

    return AiNoteAction(
      type: type,
      noteId: (json['id'] ?? json['noteId']) as String?,
      title: json['title'] as String?,
      category: json['category'] as String?,
      appendText: json['appendText'] as String?,
      itemText: json['itemText'] as String?,
      isChecked: json['isChecked'] as bool?,
      isPinned: json['isPinned'] as bool?,
      blocks: parsedBlocks,
    );
  }
}

class AiAgentResponse {
  const AiAgentResponse({
    required this.reply,
    this.actions = const [],
  });

  final String reply;
  final List<AiNoteAction> actions;
}

/// Multi-provider AI Agent service (OpenAI GPT, Anthropic Claude,
/// Google Gemini, and Custom OpenAI-compatible APIs) that both answers
/// questions grounded in notes and executes requested actions on notes.
class AiAgentService {
  AiAgentService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Builds a structured Persian context including exact note IDs so the AI
  /// can read trends and target specific notes for updates/checklists/pins.
  String buildNotesContext(List<Note> notes) {
    if (notes.isEmpty) {
      return 'کاربر هنوز هیچ یادداشتی ثبت نکرده است.';
    }

    final sorted = List<Note>.from(notes)
      ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));

    final buffer = StringBuffer()
      ..writeln('تعداد کل یادداشت‌ها: ${sorted.length}')
      ..writeln('یادداشت‌ها به ترتیب زمانی (از قدیمی‌ترین به جدیدترین):')
      ..writeln('---');

    for (var i = 0; i < sorted.length; i++) {
      final n = sorted[i];
      final date = JalaliDateFormatter.formatFull(n.updatedAt);
      final stats = n.checklistStats;
      buffer.writeln('یادداشت ${i + 1} (ID: ${n.id}):');
      buffer.writeln('عنوان: ${n.title.isEmpty ? "بدون تیتر" : n.title}');
      buffer.writeln('دسته‌بندی: ${n.category}');
      buffer.writeln('سنجاق‌شده: ${n.isPinned ? "بله" : "خیر"}');
      buffer.writeln('تاریخ: $date');
      if (stats.total > 0) {
        buffer.writeln('وضعیت چک‌لیست: ${stats.done} از ${stats.total} انجام شده');
      }
      final body = n.toShareableText();
      if (body.isNotEmpty) {
        buffer.writeln('محتوا:\n$body');
      }
      buffer.writeln('---');
    }

    return buffer.toString();
  }

  String _buildSystemPrompt(List<Note> notes) {
    final context = buildNotesContext(notes);
    return '''
تو دستیار هوشمند و عامل اجرایی اپلیکیشن «فارسی نوت» هستی.
وظیفه تو:
1) پاسخ دقیق، مفید و محترمانه به سوالات کاربر به زبان فارسی بر اساس یادداشت‌ها و روند زمانی آن‌ها.
2) اگر کاربر از تو خواست کاری روی یادداشت‌ها انجام دهی (مثل ساخت یادداشت جدید، افزودن متن یا چک‌لیست، تیک زدن آیتم چک‌لیست، سنجاق کردن یا حذف یادداشت)، علاوه بر پاسخ فارسی، در انتهای پیام دقیقاً یک بلوک XML با فرمت زیر قرار بده:
<actions>
[
  {"type": "create_note", "title": "عنوان", "category": "شخصی|کاری|ایده‌ها|خرید", "blocks": [{"type": "paragraph|heading|checklist|quote", "text": "متن", "isChecked": false}]},
  {"type": "update_note", "id": "NOTE_ID", "title": "عنوان جدید اختیاری", "category": "اختیاری", "appendText": "متن یا آیتم جدید برای افزودن به انتهای یادداشت"},
  {"type": "toggle_checklist", "noteId": "NOTE_ID", "itemText": "متن یا بخشی از متن آیتم", "isChecked": true},
  {"type": "pin_note", "id": "NOTE_ID", "isPinned": true},
  {"type": "delete_note", "id": "NOTE_ID"}
]
</actions>
اگر کاربر فقط سوال پرسید و تغییری نخواست، اصلاً تگ <actions> نگذار.

$context
''';
  }

  AiAgentResponse parseResponse(String rawText) {
    final regex = RegExp(r'<actions>\s*([\s\S]*?)\s*</actions>', multiLine: true);
    final match = regex.firstMatch(rawText);
    if (match == null) {
      return AiAgentResponse(reply: rawText.trim());
    }

    final cleanReply = rawText.replaceAll(regex, '').trim();
    final jsonPart = match.group(1)?.trim() ?? '[]';
    try {
      final decoded = jsonDecode(jsonPart) as List<dynamic>;
      final actions = decoded
          .map((e) => AiNoteAction.fromJson(e as Map<String, dynamic>))
          .toList();
      return AiAgentResponse(
        reply: cleanReply.isEmpty ? 'انجام شد.' : cleanReply,
        actions: actions,
      );
    } catch (_) {
      return AiAgentResponse(reply: cleanReply.isEmpty ? rawText : cleanReply);
    }
  }

  /// Applies [actions] returned by the AI to [currentNotes] and returns
  /// the updated notes list plus human-readable Persian summaries.
  ({List<Note> notes, List<String> summaries}) applyActions(
    List<Note> currentNotes,
    List<AiNoteAction> actions,
  ) {
    final updated = List<Note>.from(currentNotes);
    final summaries = <String>[];
    final now = DateTime.now();

    for (final action in actions) {
      switch (action.type) {
        case AiNoteActionType.createNote:
          final id = (now.microsecondsSinceEpoch + summaries.length).toString();
          final newBlocks = action.blocks.isNotEmpty
              ? action.blocks
              : [
                  if ((action.appendText ?? '').trim().isNotEmpty)
                    NoteBlock(
                      id: '${id}_b0',
                      type: NoteBlockType.paragraph,
                      text: action.appendText!.trim(),
                    ),
                ];
          final title = (action.title ?? 'یادداشت جدید').trim();
          updated.insert(
            0,
            Note(
              id: id,
              title: title,
              category: action.category ?? 'شخصی',
              createdAt: now,
              updatedAt: now,
              blocks: newBlocks,
            ),
          );
          summaries.add('یادداشت «$title» ساخته شد');

        case AiNoteActionType.updateNote:
          final idx = updated.indexWhere((n) => n.id == action.noteId);
          if (idx >= 0) {
            final target = updated[idx];
            final nextBlocks = List<NoteBlock>.from(target.effectiveBlocks);
            if ((action.appendText ?? '').trim().isNotEmpty) {
              nextBlocks.add(
                NoteBlock(
                  id: '${now.microsecondsSinceEpoch}_${nextBlocks.length}',
                  type: NoteBlockType.paragraph,
                  text: action.appendText!.trim(),
                ),
              );
            }
            nextBlocks.addAll(action.blocks);
            updated[idx] = target.copyWith(
              title: action.title ?? target.title,
              category: action.category ?? target.category,
              blocks: nextBlocks,
              updatedAt: now,
            );
            summaries.add('یادداشت «${updated[idx].title}» به‌روزرسانی شد');
          }

        case AiNoteActionType.toggleChecklist:
          final idx = updated.indexWhere((n) => n.id == action.noteId);
          if (idx >= 0) {
            final target = updated[idx];
            final needle = (action.itemText ?? '').trim().toLowerCase();
            final nextBlocks = target.effectiveBlocks.map((b) {
              if (b.type == NoteBlockType.checklist &&
                  (needle.isEmpty ||
                      b.text.toLowerCase().contains(needle))) {
                return b.copyWith(isChecked: action.isChecked ?? !b.isChecked);
              }
              return b;
            }).toList();
            updated[idx] = target.copyWith(blocks: nextBlocks, updatedAt: now);
            summaries.add('چک‌لیست «${target.title}» تغییر کرد');
          }

        case AiNoteActionType.pinNote:
          final idx = updated.indexWhere((n) => n.id == action.noteId);
          if (idx >= 0) {
            final target = updated[idx];
            final pinned = action.isPinned ?? !target.isPinned;
            updated[idx] = target.copyWith(isPinned: pinned);
            summaries.add(
              pinned
                  ? 'یادداشت «${target.title}» سنجاق شد'
                  : 'سنجاق «${target.title}» برداشته شد',
            );
          }

        case AiNoteActionType.deleteNote:
          final idx = updated.indexWhere((n) => n.id == action.noteId);
          if (idx >= 0) {
            final title = updated[idx].title;
            updated.removeAt(idx);
            summaries.add('یادداشت «$title» حذف شد');
          }
      }
    }

    return (notes: updated, summaries: summaries);
  }

  Future<AiAgentResponse> askAgent({
    required AiProviderConfig config,
    required List<Note> notes,
    required List<AiChatMessage> history,
    required String question,
  }) async {
    if (!config.isConfigured) {
      throw Exception('کلید API برای ${config.displayName} تنظیم نشده است.');
    }

    final systemPrompt = _buildSystemPrompt(notes);
    final String rawReply;

    switch (config.type) {
      case AiProviderType.openai:
      case AiProviderType.custom:
        rawReply = await _callOpenAiCompatible(
          config: config,
          systemPrompt: systemPrompt,
          history: history,
          question: question,
        );
      case AiProviderType.claude:
        rawReply = await _callClaude(
          config: config,
          systemPrompt: systemPrompt,
          history: history,
          question: question,
        );
      case AiProviderType.gemini:
        rawReply = await _callGemini(
          config: config,
          systemPrompt: systemPrompt,
          history: history,
          question: question,
        );
    }

    return parseResponse(rawReply);
  }

  Future<String> _callOpenAiCompatible({
    required AiProviderConfig config,
    required String systemPrompt,
    required List<AiChatMessage> history,
    required String question,
  }) async {
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': systemPrompt},
      for (final m in history.where((m) => !m.isError))
        {'role': m.isUser ? 'user' : 'assistant', 'content': m.text},
      {'role': 'user', 'content': question},
    ];

    final response = await _client.post(
      Uri.parse(config.effectiveBaseUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${config.apiKey.trim()}',
      },
      body: jsonEncode({
        'model': config.effectiveModel,
        'messages': messages,
        'temperature': 0.4,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'خطای سرور (${response.statusCode}): ${_extractError(response.body)}',
      );
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes))
        as Map<String, dynamic>;
    final choices = data['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('پاسخی از مدل دریافت نشد.');
    }
    final message = choices.first['message'] as Map<String, dynamic>?;
    return (message?['content'] as String?)?.trim() ?? '';
  }

  Future<String> _callClaude({
    required AiProviderConfig config,
    required String systemPrompt,
    required List<AiChatMessage> history,
    required String question,
  }) async {
    final messages = <Map<String, String>>[
      for (final m in history.where((m) => !m.isError))
        {'role': m.isUser ? 'user' : 'assistant', 'content': m.text},
      {'role': 'user', 'content': question},
    ];

    final response = await _client.post(
      Uri.parse(config.effectiveBaseUrl),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': config.apiKey.trim(),
        'anthropic-version': '2023-06-01',
      },
      body: jsonEncode({
        'model': config.effectiveModel,
        'max_tokens': 1024,
        'system': systemPrompt,
        'messages': messages,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'خطای Claude (${response.statusCode}): ${_extractError(response.body)}',
      );
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes))
        as Map<String, dynamic>;
    final content = data['content'] as List<dynamic>?;
    if (content == null || content.isEmpty) {
      throw Exception('پاسخی از Claude دریافت نشد.');
    }
    return (content.first['text'] as String?)?.trim() ?? '';
  }

  Future<String> _callGemini({
    required AiProviderConfig config,
    required String systemPrompt,
    required List<AiChatMessage> history,
    required String question,
  }) async {
    final base = config.effectiveBaseUrl.replaceAll(RegExp(r'/$'), '');
    final uri = Uri.parse(
      '$base/models/${config.effectiveModel}:generateContent?key=${config.apiKey.trim()}',
    );

    final contents = <Map<String, dynamic>>[
      for (final m in history.where((m) => !m.isError))
        {
          'role': m.isUser ? 'user' : 'model',
          'parts': [
            {'text': m.text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': question},
        ],
      },
    ];

    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'system_instruction': {
          'parts': [
            {'text': systemPrompt},
          ],
        },
        'contents': contents,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'خطای Gemini (${response.statusCode}): ${_extractError(response.body)}',
      );
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes))
        as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('پاسخی از Gemini دریافت نشد.');
    }
    final parts = candidates.first['content']?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw Exception('پاسخ خالی از Gemini.');
    }
    return (parts.first['text'] as String?)?.trim() ?? '';
  }

  String _extractError(String body) {
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final err = decoded['error'];
      if (err is Map<String, dynamic>) {
        return (err['message'] as String?) ?? body;
      }
      return err?.toString() ?? body;
    } catch (_) {
      return body;
    }
  }
}
