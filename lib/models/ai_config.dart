/// Supported AI model providers configurable in Settings.
enum AiProviderType {
  openai,
  claude,
  gemini,
  custom,
}

/// Configuration for a single AI provider (API key, model, and endpoint).
class AiProviderConfig {
  const AiProviderConfig({
    required this.type,
    this.apiKey = '',
    this.model = '',
    this.baseUrl = '',
  });

  final AiProviderType type;
  final String apiKey;
  final String model;
  final String baseUrl;

  bool get isConfigured => apiKey.trim().isNotEmpty;

  String get displayName {
    switch (type) {
      case AiProviderType.openai:
        return 'OpenAI (GPT)';
      case AiProviderType.claude:
        return 'Anthropic (Claude)';
      case AiProviderType.gemini:
        return 'Google (Gemini)';
      case AiProviderType.custom:
        return 'API سفارشی (OpenAI-Compatible)';
    }
  }

  String get defaultModel {
    switch (type) {
      case AiProviderType.openai:
        return 'gpt-4o-mini';
      case AiProviderType.claude:
        return 'claude-3-5-sonnet-latest';
      case AiProviderType.gemini:
        return 'gemini-2.0-flash';
      case AiProviderType.custom:
        return 'gpt-4o-mini';
    }
  }

  String get defaultBaseUrl {
    switch (type) {
      case AiProviderType.openai:
        return 'https://api.openai.com/v1/chat/completions';
      case AiProviderType.claude:
        return 'https://api.anthropic.com/v1/messages';
      case AiProviderType.gemini:
        return 'https://generativelanguage.googleapis.com/v1beta';
      case AiProviderType.custom:
        return 'https://openrouter.ai/api/v1/chat/completions';
    }
  }

  String get effectiveModel => model.trim().isEmpty ? defaultModel : model.trim();
  String get effectiveBaseUrl =>
      baseUrl.trim().isEmpty ? defaultBaseUrl : baseUrl.trim();

  AiProviderConfig copyWith({
    String? apiKey,
    String? model,
    String? baseUrl,
  }) {
    return AiProviderConfig(
      type: type,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
      baseUrl: baseUrl ?? this.baseUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'apiKey': apiKey,
      'model': model,
      'baseUrl': baseUrl,
    };
  }

  factory AiProviderConfig.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? AiProviderType.openai.name;
    final parsedType = AiProviderType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => AiProviderType.openai,
    );
    return AiProviderConfig(
      type: parsedType,
      apiKey: (json['apiKey'] as String?) ?? '',
      model: (json['model'] as String?) ?? '',
      baseUrl: (json['baseUrl'] as String?) ?? '',
    );
  }
}

/// Complete AI settings holding all provider configurations and active selection.
class AiSettings {
  const AiSettings({
    this.activeProvider = AiProviderType.openai,
    this.configs = const {},
  });

  final AiProviderType activeProvider;
  final Map<AiProviderType, AiProviderConfig> configs;

  AiProviderConfig configFor(AiProviderType type) {
    return configs[type] ?? AiProviderConfig(type: type);
  }

  AiProviderConfig get activeConfig => configFor(activeProvider);

  AiSettings copyWith({
    AiProviderType? activeProvider,
    Map<AiProviderType, AiProviderConfig>? configs,
  }) {
    return AiSettings(
      activeProvider: activeProvider ?? this.activeProvider,
      configs: configs ?? this.configs,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'activeProvider': activeProvider.name,
      'configs': configs.map(
        (key, value) => MapEntry(key.name, value.toJson()),
      ),
    };
  }

  factory AiSettings.fromJson(Map<String, dynamic> json) {
    final activeName =
        json['activeProvider'] as String? ?? AiProviderType.openai.name;
    final active = AiProviderType.values.firstWhere(
      (t) => t.name == activeName,
      orElse: () => AiProviderType.openai,
    );

    final rawConfigs = json['configs'] as Map<String, dynamic>? ?? {};
    final parsedConfigs = <AiProviderType, AiProviderConfig>{};
    for (final entry in rawConfigs.entries) {
      final type = AiProviderType.values.where((t) => t.name == entry.key);
      if (type.isNotEmpty) {
        parsedConfigs[type.first] = AiProviderConfig.fromJson(
          entry.value as Map<String, dynamic>,
        );
      }
    }

    return AiSettings(
      activeProvider: active,
      configs: parsedConfigs,
    );
  }
}
