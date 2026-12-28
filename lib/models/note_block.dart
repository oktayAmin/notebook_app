/// Supported Gutenberg-style content block types inside a note.
enum NoteBlockType {
  paragraph,
  heading,
  checklist,
  image,
  quote,
  divider,
}

/// A single structured content block inside a [Note].
class NoteBlock {
  const NoteBlock({
    required this.id,
    required this.type,
    this.text = '',
    this.isChecked = false,
    this.imagePath,
  });

  final String id;
  final NoteBlockType type;
  final String text;
  final bool isChecked;
  final String? imagePath;

  NoteBlock copyWith({
    String? id,
    NoteBlockType? type,
    String? text,
    bool? isChecked,
    String? imagePath,
  }) {
    return NoteBlock(
      id: id ?? this.id,
      type: type ?? this.type,
      text: text ?? this.text,
      isChecked: isChecked ?? this.isChecked,
      imagePath: imagePath ?? this.imagePath,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'text': text,
      'isChecked': isChecked,
      'imagePath': imagePath,
    };
  }

  factory NoteBlock.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? NoteBlockType.paragraph.name;
    final parsedType = NoteBlockType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => NoteBlockType.paragraph,
    );
    return NoteBlock(
      id: (json['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      type: parsedType,
      text: (json['text'] as String?) ?? '',
      isChecked: (json['isChecked'] as bool?) ?? false,
      imagePath: json['imagePath'] as String?,
    );
  }
}
