import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/utils/jalali_date.dart';
import '../models/ai_config.dart';
import '../models/note.dart';

class AiChatMessage {
  const AiChatMessage({
    required this.isUser,
    required this.text,
    this.isError = false,
  });

  final bool isUser;
  final String text;
  final bool isError;
}

/// Multi-provider AI Agent service (OpenAI GPT, Anthropic Claude,
/// Google Gemini, and Custom OpenAI-compatible APIs) grounded in the user's notes.
class AiAgentService {
  AiAgentService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Builds a structured Persian context from the user's notes sorted chronologically
  /// so the AI understands both content and progression/trends across notes.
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
      buffer.writeln('یادداشت ${i + 1}:');
      buffer.writeln('عنوان: ${n.title.isEmpty ? "بدون تیتر" : n.title}');
      buffer.writeln('دسته‌بندی: ${n.category}');
      if (n.tags.isNotEmpty) {
        buffer.writeln('برچسب‌ها: ${n.tags.join("، ")}');
      }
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
تو دستیار هوشمند و تحلیل‌گر اپلیکیشن «فارسی نوت» هستی.
وظیفه تو پاسخ دقیق، مفید و محترمانه به سوالات کاربر به زبان فارسی بر اساس یادداشت‌های زیر و روند تغییرات آن‌ها در طول زمان است.
اگر کاربر درباره خلاصه، روند پیشرفت کارها، کارهای انجام نشده در چک‌لیست‌ها، یا موضوع خاصی در یادداشت‌هایش پرسید، به عنوان یادداشت‌های مرتبط اشاره کن و پاسخ دقیق بده.
اگر اطلاعاتی در یادداشت‌ها وجود نداشت، صادقانه بگو که در یادداشت‌ها ثبت نشده است.

$context
''';
  }

  Future<String> askAgent({
    required AiProviderConfig config,
    required List<Note> notes,
    required List<AiChatMessage> history,
    required String question,
  }) async {
    if (!config.isConfigured) {
      throw Exception('کلید API برای ${config.displayName} تنظیم نشده است.');
    }

    final systemPrompt = _buildSystemPrompt(notes);

    switch (config.type) {
      case AiProviderType.openai:
      case AiProviderType.custom:
        return _callOpenAiCompatible(
          config: config,
          systemPrompt: systemPrompt,
          history: history,
          question: question,
        );
      case AiProviderType.claude:
        return _callClaude(
          config: config,
          systemPrompt: systemPrompt,
          history: history,
          question: question,
        );
      case AiProviderType.gemini:
        return _callGemini(
          config: config,
          systemPrompt: systemPrompt,
          history: history,
          question: question,
        );
    }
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
