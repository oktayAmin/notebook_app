import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/ai_config.dart';

/// Fetches available model IDs directly from the configured provider's API Key.
class ModelFetcherService {
  ModelFetcherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<String>> fetchModels(AiProviderConfig config) async {
    final key = config.apiKey.trim();
    if (key.isEmpty) {
      throw Exception('ابتدا کلید API را وارد کنید.');
    }

    switch (config.type) {
      case AiProviderType.gemini:
        return _fetchGeminiModels(config.effectiveBaseUrl, key);
      case AiProviderType.claude:
        return _fetchClaudeModels(config.effectiveBaseUrl, key);
      case AiProviderType.openai:
      case AiProviderType.custom:
        return _fetchOpenAiCompatibleModels(
          config.effectiveBaseUrl,
          key,
          filterChatOnly: config.type == AiProviderType.openai,
        );
    }
  }

  Future<List<String>> _fetchGeminiModels(String baseUrl, String apiKey) async {
    final base = baseUrl.replaceAll(RegExp(r'/$'), '');
    final uri = Uri.parse('$base/models?key=$apiKey');
    final response = await _client.get(uri);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('خطا در دریافت مدل‌های Gemini (${response.statusCode})');
    }

    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final rawModels = data['models'] as List<dynamic>? ?? [];

    final models = <String>[];
    for (final item in rawModels) {
      final map = item as Map<String, dynamic>;
      final methods = (map['supportedGenerationMethods'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [];
      if (!methods.contains('generateContent')) continue;

      final fullName = (map['name'] as String?) ?? '';
      final id = fullName.replaceFirst('models/', '').trim();
      if (id.isNotEmpty && !id.contains('embedding')) {
        models.add(id);
      }
    }

    models.sort((a, b) => b.compareTo(a));
    if (models.isEmpty) {
      throw Exception('هیچ مدل فعالی برای generateContent یافت نشد.');
    }
    return models;
  }

  Future<List<String>> _fetchClaudeModels(String baseUrl, String apiKey) async {
    final uri = Uri.parse(
      baseUrl.replaceAll(RegExp(r'/messages$'), '/models'),
    );
    final response = await _client.get(
      uri,
      headers: {
        'x-api-key': apiKey,
        'anthropic-version': '2023-06-01',
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('خطا در دریافت مدل‌های Claude (${response.statusCode})');
    }

    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final rawData = data['data'] as List<dynamic>? ?? [];
    final models = rawData
        .map((e) => ((e as Map<String, dynamic>)['id'] as String?) ?? '')
        .where((id) => id.isNotEmpty)
        .toList();

    if (models.isEmpty) {
      throw Exception('مدلی از سرور Claude دریافت نشد.');
    }
    return models;
  }

  Future<List<String>> _fetchOpenAiCompatibleModels(
    String baseUrl,
    String apiKey, {
    required bool filterChatOnly,
  }) async {
    final modelsUrl = baseUrl
        .replaceAll(RegExp(r'/chat/completions$'), '/models')
        .replaceAll(RegExp(r'/responses$'), '/models');

    final response = await _client.get(
      Uri.parse(modelsUrl),
      headers: {
        'Authorization': 'Bearer $apiKey',
      },
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('خطا در دریافت مدل‌ها (${response.statusCode})');
    }

    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final rawData = data['data'] as List<dynamic>? ?? [];

    var models = rawData
        .map((e) => ((e as Map<String, dynamic>)['id'] as String?) ?? '')
        .where((id) => id.isNotEmpty)
        .toList();

    if (filterChatOnly) {
      final filtered = models
          .where(
            (id) =>
                (id.startsWith('gpt-') || id.startsWith('o')) &&
                !id.contains('realtime') &&
                !id.contains('audio') &&
                !id.contains('transcribe') &&
                !id.contains('tts') &&
                !id.contains('image'),
          )
          .toList();
      if (filtered.isNotEmpty) {
        models = filtered;
      }
    }

    models.sort();
    if (models.isEmpty) {
      throw Exception('مدلی از سرور دریافت نشد.');
    }
    return models;
  }
}
