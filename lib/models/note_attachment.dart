import 'package:flutter/foundation.dart';

/// An image that has already been copied into the local library.
@immutable
class NoteAttachment {
  const NoteAttachment({
    required this.id,
    required this.relativePath,
    required this.fileName,
    required this.sizeBytes,
  });

  final String id;

  /// Path relative to the local library root, always using `/` separators.
  final String relativePath;
  final String fileName;
  final int sizeBytes;

  Map<String, Object?> toJson() => {
    'id': id,
    'relativePath': relativePath,
    'fileName': fileName,
    'sizeBytes': sizeBytes,
  };

  factory NoteAttachment.fromJson(Map<String, Object?> json) {
    return NoteAttachment(
      id: json['id']! as String,
      relativePath: json['relativePath']! as String,
      fileName: json['fileName'] as String? ?? '图片',
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is NoteAttachment && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A file that is staged in the composer and copied into the library on save.
@immutable
class ImageInput {
  const ImageInput({required this.sourcePath, required this.fileName});

  final String sourcePath;
  final String fileName;
}
