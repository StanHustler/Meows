import 'package:flutter/foundation.dart';

import 'note_attachment.dart';

@immutable
class Note {
  const Note({
    required this.id,
    required this.content,
    required this.tagIds,
    required this.attachments,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String content;
  final List<String> tagIds;
  final List<NoteAttachment> attachments;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isEmpty => content.trim().isEmpty && attachments.isEmpty;

  Note copyWith({
    String? content,
    List<String>? tagIds,
    List<NoteAttachment>? attachments,
    DateTime? updatedAt,
  }) {
    return Note(
      id: id,
      content: content ?? this.content,
      tagIds: List<String>.unmodifiable(tagIds ?? this.tagIds),
      attachments: List<NoteAttachment>.unmodifiable(
        attachments ?? this.attachments,
      ),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'content': content,
    'tagIds': tagIds,
    'attachments': attachments.map((item) => item.toJson()).toList(),
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory Note.fromJson(Map<String, Object?> json) {
    final createdAt =
        DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
        DateTime.now();
    return Note(
      id: json['id']! as String,
      content: json['content'] as String? ?? '',
      tagIds: (json['tagIds'] as List<Object?>? ?? const [])
          .whereType<String>()
          .toList(growable: false),
      attachments: (json['attachments'] as List<Object?>? ?? const [])
          .whereType<Map<Object?, Object?>>()
          .map(
            (item) => NoteAttachment.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          )
          .toList(growable: false),
      createdAt: createdAt,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toLocal() ??
          createdAt,
    );
  }
}
