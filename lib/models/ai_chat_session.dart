import '../services/ai_agent_service.dart';

/// A persisted AI conversation thread.
class AiChatSession {
  const AiChatSession({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.messages,
  });

  final String id;
  final String title;
  final DateTime updatedAt;
  final List<AiChatMessage> messages;

  AiChatSession copyWith({
    String? id,
    String? title,
    DateTime? updatedAt,
    List<AiChatMessage>? messages,
  }) {
    return AiChatSession(
      id: id ?? this.id,
      title: title ?? this.title,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'updatedAt': updatedAt.toIso8601String(),
      'messages': messages
          .map(
            (m) => {
              'isUser': m.isUser,
              'text': m.text,
              'isError': m.isError,
              'appliedActions': m.appliedActions,
            },
          )
          .toList(),
    };
  }

  factory AiChatSession.fromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'] as List<dynamic>? ?? [];
    return AiChatSession(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? 'گفتگوی جدید',
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      messages: rawMsgs.map((item) {
        final map = item as Map<String, dynamic>;
        final rawActions = map['appliedActions'] as List<dynamic>?;
        return AiChatMessage(
          isUser: (map['isUser'] as bool?) ?? false,
          text: (map['text'] as String?) ?? '',
          isError: (map['isError'] as bool?) ?? false,
          appliedActions: rawActions?.map((e) => e.toString()).toList() ?? const [],
        );
      }).toList(),
    );
  }
}
