import 'package:flutter/foundation.dart';

@immutable
class NoteTag {
  const NoteTag({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  final String id;
  final String name;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory NoteTag.fromJson(Map<String, Object?> json) {
    return NoteTag(
      id: json['id']! as String,
      name: json['name']! as String,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NoteTag && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}
