import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/note.dart';
import '../models/note_attachment.dart';
import '../models/note_tag.dart';
import '../utils/id.dart';

const int _schemaVersion = 1;

const Set<String> _supportedImageExtensions = {
  '.png',
  '.jpg',
  '.jpeg',
  '.gif',
  '.webp',
  '.bmp',
};

class StoreException implements Exception {
  const StoreException(this.message);

  final String message;

  @override
  String toString() => message;
}

class StoreSnapshot {
  const StoreSnapshot({required this.notes, required this.tags, this.warning});

  final List<Note> notes;
  final List<NoteTag> tags;
  final String? warning;
}

/// JSON + image files stored inside the application's support directory.
///
/// Every mutation writes the complete snapshot to disk. A previous copy is kept
/// as a lightweight safety net against interrupted writes.
class LocalStore {
  LocalStore({required this.root});

  final Directory root;

  static Future<LocalStore> open() async {
    final support = await getApplicationSupportDirectory();
    return LocalStore(root: Directory(support.path));
  }

  File get dataFile => File(p.join(root.path, 'meows.json'));
  File get _tempFile => File(p.join(root.path, 'meows.json.tmp'));
  File get _backupFile => File(p.join(root.path, 'meows.json.bak'));
  Directory get imagesDirectory => Directory(p.join(root.path, 'images'));

  Future<void> ensureReady() async {
    await root.create(recursive: true);
    await imagesDirectory.create(recursive: true);
  }

  Future<StoreSnapshot> load() async {
    await ensureReady();
    String? warning;

    File? source = await _exists(dataFile) ? dataFile : null;
    if (source == null && await _exists(_backupFile)) {
      source = _backupFile;
      warning = '主数据文件缺失，已从本地备份恢复。';
    }

    if (source == null) {
      return const StoreSnapshot(notes: [], tags: []);
    }

    String raw;
    try {
      raw = await source.readAsString();
    } catch (_) {
      source = await _recoverFromBackup(source);
      if (source == null) {
        return const StoreSnapshot(
          notes: [],
          tags: [],
          warning: '读取本地数据失败，已打开空白笔记库。',
        );
      }
      raw = await source.readAsString();
      warning = '读取主数据文件失败，已从本地备份恢复。';
    }

    try {
      return _decodeSnapshot(raw, warning: warning);
    } on FormatException {
      if (source.path != dataFile.path && await _exists(dataFile)) {
        await dataFile.rename(
          '${dataFile.path}.corrupt-${DateTime.now().millisecondsSinceEpoch}',
        );
      }
      if (await _exists(_backupFile)) {
        try {
          final backupRaw = await _backupFile.readAsString();
          final snapshot = _decodeSnapshot(
            backupRaw,
            warning: '主数据文件已损坏，已从本地备份恢复。',
          );
          await _restorePrimaryFromBackup(backupRaw);
          return snapshot;
        } on FormatException {
          // Fall through to an empty library.
        }
      }
      return StoreSnapshot(
        notes: const [],
        tags: const [],
        warning: '本地数据文件无法读取，原文件已保留备份。',
      );
    }
  }

  Future<File?> _recoverFromBackup(File failedSource) async {
    if (!await _exists(_backupFile)) {
      return null;
    }
    if (failedSource.path == dataFile.path) {
      try {
        await dataFile.rename(
          '${dataFile.path}.corrupt-${DateTime.now().millisecondsSinceEpoch}',
        );
      } catch (_) {
        // The backup can still be read even if the corrupt file is locked.
      }
    }
    return _backupFile;
  }

  Future<void> _restorePrimaryFromBackup(String raw) async {
    try {
      await dataFile.writeAsString(raw, flush: true);
    } catch (_) {
      // Loading from the backup is sufficient; a later save can try again.
    }
  }

  StoreSnapshot _decodeSnapshot(String raw, {String? warning}) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Unexpected data file shape.');
    }
    final notesJson = decoded['notes'];
    final tagsJson = decoded['tags'];

    final tags = <NoteTag>[];
    if (tagsJson is List) {
      for (final item in tagsJson) {
        if (item is! Map) {
          continue;
        }
        try {
          tags.add(
            NoteTag.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          );
        } catch (_) {
          // Skip an individual malformed tag rather than losing the library.
        }
      }
    }

    final notes = <Note>[];
    if (notesJson is List) {
      for (final item in notesJson) {
        if (item is! Map) {
          continue;
        }
        try {
          notes.add(
            Note.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
          );
        } catch (_) {
          // Skip an individual malformed note rather than losing the library.
        }
      }
    }

    return StoreSnapshot(notes: notes, tags: tags, warning: warning);
  }

  Future<void> save(List<Note> notes, List<NoteTag> tags) async {
    await ensureReady();
    final payload = jsonEncode({
      'schemaVersion': _schemaVersion,
      'savedAt': DateTime.now().toUtc().toIso8601String(),
      'tags': tags.map((tag) => tag.toJson()).toList(),
      'notes': notes.map((note) => note.toJson()).toList(),
    });

    await _tempFile.writeAsString(payload, flush: true);

    if (await _exists(dataFile)) {
      try {
        if (await _exists(_backupFile)) {
          await _backupFile.delete();
        }
        await dataFile.rename(_backupFile.path);
      } catch (_) {
        // If the rename fails we still attempt the primary write below.
      }
    }

    try {
      await _tempFile.rename(dataFile.path);
    } catch (_) {
      if (!await _exists(dataFile) && await _exists(_backupFile)) {
        try {
          await _backupFile.rename(dataFile.path);
        } catch (_) {
          // Keep the original error below.
        }
      }
      if (await _exists(_tempFile)) {
        await _tempFile.delete();
      }
      rethrow;
    }
  }

  Future<NoteAttachment> importImage(ImageInput input) async {
    await ensureReady();
    final source = File(input.sourcePath);
    if (!await _exists(source)) {
      throw const StoreException('找不到这张图片，请重新选择。');
    }

    final extension = p.extension(input.fileName).toLowerCase();
    if (!_supportedImageExtensions.contains(extension)) {
      throw const StoreException('暂不支持这种图片格式。');
    }

    final id = newId();
    final relativePath = 'images/$id$extension';
    final destination = File(
      p.joinAll(<String>[root.path, ...relativePath.split('/')]),
    );

    try {
      await source.copy(destination.path);
    } on FileSystemException {
      throw const StoreException('图片保存失败，请检查磁盘空间后重试。');
    }

    return NoteAttachment(
      id: id,
      relativePath: relativePath,
      fileName: input.fileName,
      sizeBytes: await destination.length(),
    );
  }

  String resolveAttachmentPath(NoteAttachment attachment) {
    final normalized = p.normalize(
      p.joinAll(<String>[root.path, ...attachment.relativePath.split('/')]),
    );
    if (!p.isWithin(root.path, normalized)) {
      throw const StoreException('图片路径无效。');
    }
    return normalized;
  }

  Future<void> deleteImage(NoteAttachment attachment) async {
    try {
      final file = File(resolveAttachmentPath(attachment));
      if (await _exists(file)) {
        await file.delete();
      }
    } catch (_) {
      // Orphaned image files are harmless and should not block note edits.
    }
  }

  Future<bool> _exists(FileSystemEntity entity) async {
    try {
      return await entity.exists();
    } catch (_) {
      return false;
    }
  }
}
