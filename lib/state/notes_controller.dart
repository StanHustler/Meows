import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../models/note.dart';
import '../models/note_attachment.dart';
import '../models/note_tag.dart';
import '../utils/id.dart';
import '../utils/tag_parser.dart';

class NotesController extends ChangeNotifier {
  NotesController({required this.store});

  final LocalStore store;

  final List<Note> _notes = [];
  final List<NoteTag> _tags = [];
  Future<void> _saveTail = Future.value();

  String? _selectedTagId;
  DateTime? _selectedDay;
  String? _storageError;
  String? _loadWarning;
  bool _isReady = false;

  bool get isReady => _isReady;
  String? get storageError => _storageError;
  String? get loadWarning => _loadWarning;
  String? get selectedTagId => _selectedTagId;
  DateTime? get selectedDay => _selectedDay;

  bool get hasActiveFilter => _selectedTagId != null || _selectedDay != null;

  List<Note> get notes => List<Note>.unmodifiable(_notes);

  List<NoteTag> get tags {
    final sorted = List<NoteTag>.of(_tags);
    sorted.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return List<NoteTag>.unmodifiable(sorted);
  }

  List<Note> get visibleNotes {
    final scoped = _tagScopedNotes();
    final day = _selectedDay;
    if (day == null) {
      return List<Note>.unmodifiable(scoped);
    }
    return List<Note>.unmodifiable(
      scoped.where((note) => _isSameLocalDay(note.createdAt, day)),
    );
  }

  List<Note> _tagScopedNotes() {
    final tagId = _selectedTagId;
    if (tagId == null) {
      return _notes;
    }
    return _notes.where((note) => note.tagIds.contains(tagId)).toList();
  }

  /// Number of notes per local calendar day, respecting the active tag filter
  /// but ignoring the selected day so the calendar keeps its highlights while
  /// a day is being viewed.
  Map<DateTime, int> get noteCountsByDay {
    final counts = <DateTime, int>{};
    for (final note in _tagScopedNotes()) {
      final local = note.createdAt.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      counts[day] = (counts[day] ?? 0) + 1;
    }
    return counts;
  }

  /// Number of calendar days from the oldest note's local date through today.
  ///
  /// Both endpoints are included, so a first note written today counts as one
  /// day. Returns 0 when there are no notes.
  int get daysSinceFirstNote {
    if (_notes.isEmpty) {
      return 0;
    }
    var oldest = _notes.first.createdAt.toLocal();
    for (final note in _notes) {
      final local = note.createdAt.toLocal();
      if (local.isBefore(oldest)) {
        oldest = local;
      }
    }
    final now = DateTime.now();
    final start = DateTime.utc(oldest.year, oldest.month, oldest.day);
    final today = DateTime.utc(now.year, now.month, now.day);
    final days = today.difference(start).inDays + 1;
    return days < 1 ? 0 : days;
  }

  NoteTag? get selectedTag {
    final id = _selectedTagId;
    if (id == null) {
      return null;
    }
    for (final tag in _tags) {
      if (tag.id == id) {
        return tag;
      }
    }
    return null;
  }

  Map<String, int> get tagNoteCounts {
    final counts = <String, int>{};
    for (final note in _notes) {
      for (final tagId in note.tagIds) {
        counts[tagId] = (counts[tagId] ?? 0) + 1;
      }
    }
    return counts;
  }

  Future<void> initialize() async {
    try {
      final snapshot = await store.load();
      _notes
        ..clear()
        ..addAll(snapshot.notes);
      _tags
        ..clear()
        ..addAll(snapshot.tags);
      _notes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _loadWarning = snapshot.warning;
      _storageError = null;
    } catch (error) {
      _storageError = _friendlyError(error);
      _loadWarning = '无法加载本地笔记库。';
    } finally {
      _isReady = true;
      notifyListeners();
    }
  }

  void selectAllNotes() {
    if (_selectedTagId == null && _selectedDay == null) {
      return;
    }
    _selectedTagId = null;
    _selectedDay = null;
    notifyListeners();
  }

  /// Filters the notes to a single local calendar day, or clears the day
  /// filter when [day] is null.
  void selectDay(DateTime? day) {
    final normalized = day == null
        ? null
        : DateTime(day.year, day.month, day.day);
    if (_selectedDay == normalized) {
      return;
    }
    _selectedDay = normalized;
    notifyListeners();
  }

  /// Selects [day] or clears it when it is already the active day filter.
  void toggleDay(DateTime day) {
    final normalized = DateTime(day.year, day.month, day.day);
    _selectedDay = _selectedDay == normalized ? null : normalized;
    notifyListeners();
  }

  void selectTag(String tagId) {
    if (_selectedTagId == tagId || !_tags.any((tag) => tag.id == tagId)) {
      return;
    }
    _selectedTagId = tagId;
    notifyListeners();
  }

  void selectTagByName(String name) {
    final key = name.trim().toLowerCase();
    for (final tag in _tags) {
      if (tag.name.toLowerCase() == key) {
        selectTag(tag.id);
        return;
      }
    }
  }

  NoteTag? tagById(String id) {
    for (final tag in _tags) {
      if (tag.id == id) {
        return tag;
      }
    }
    return null;
  }

  List<String> tagNamesFor(Note note) {
    final names = <String>[];
    for (final tagId in note.tagIds) {
      final tag = tagById(tagId);
      if (tag != null) {
        names.add(tag.name);
      }
    }
    return names;
  }

  Future<Note> addNote({
    required String content,
    required List<ImageInput> images,
  }) async {
    final cleanContent = content.trimRight();
    if (cleanContent.trim().isEmpty && images.isEmpty) {
      throw const StoreException('写点什么，或添加一张图片再发送。');
    }

    final imported = <NoteAttachment>[];
    try {
      for (final image in images) {
        imported.add(await store.importImage(image));
      }

      final now = DateTime.now();
      final tagsBefore = List<NoteTag>.of(_tags);
      final resolvedTagIds = _resolveTagIdsForContent(cleanContent, now);
      final note = Note(
        id: newId(),
        content: cleanContent,
        tagIds: resolvedTagIds,
        attachments: List<NoteAttachment>.unmodifiable(imported),
        createdAt: now,
        updatedAt: now,
      );

      _notes.insert(0, note);
      if (_selectedTagId != null && !note.tagIds.contains(_selectedTagId)) {
        _selectedTagId = null;
      }
      if (_selectedDay != null && !_isSameLocalDay(_selectedDay!, now)) {
        _selectedDay = null;
      }
      _storageError = null;
      notifyListeners();

      try {
        await _persist();
      } catch (error) {
        _notes.removeWhere((item) => item.id == note.id);
        _tags
          ..clear()
          ..addAll(tagsBefore);
        for (final attachment in imported) {
          await store.deleteImage(attachment);
        }
        _storageError = _friendlyError(error);
        notifyListeners();
        throw StoreException(_storageError!);
      }

      return note;
    } catch (error) {
      for (final attachment in imported) {
        await store.deleteImage(attachment);
      }
      if (error is StoreException) {
        rethrow;
      }
      throw StoreException(_friendlyError(error));
    }
  }

  Future<void> updateNote({
    required String noteId,
    required String content,
    required List<NoteAttachment> retainedAttachments,
    required List<ImageInput> newImages,
  }) async {
    final index = _notes.indexWhere((note) => note.id == noteId);
    if (index == -1) {
      throw const StoreException('这条笔记已经不存在了。');
    }

    final original = _notes[index];
    final cleanContent = content.trimRight();
    final existingIds = original.attachments
        .map((attachment) => attachment.id)
        .toSet();
    final retainedById = <String, NoteAttachment>{
      for (final attachment in original.attachments) attachment.id: attachment,
    };
    final kept = <NoteAttachment>[];
    final seenKept = <String>{};
    for (final attachment in retainedAttachments) {
      if (!existingIds.contains(attachment.id) ||
          !seenKept.add(attachment.id)) {
        continue;
      }
      kept.add(retainedById[attachment.id]!);
    }

    final imported = <NoteAttachment>[];
    try {
      for (final image in newImages) {
        imported.add(await store.importImage(image));
      }

      final finalAttachments = <NoteAttachment>[...kept, ...imported];
      if (cleanContent.trim().isEmpty && finalAttachments.isEmpty) {
        throw const StoreException('笔记不能完全为空。');
      }

      final now = DateTime.now();
      final tagsBefore = List<NoteTag>.of(_tags);
      final resolvedTagIds = _resolveTagIdsForContent(cleanContent, now);
      final updated = original.copyWith(
        content: cleanContent,
        tagIds: resolvedTagIds,
        attachments: finalAttachments,
        updatedAt: now,
      );

      _notes[index] = updated;
      _storageError = null;
      notifyListeners();

      try {
        await _persist();
      } catch (error) {
        _notes[index] = original;
        _tags
          ..clear()
          ..addAll(tagsBefore);
        for (final attachment in imported) {
          await store.deleteImage(attachment);
        }
        _storageError = _friendlyError(error);
        notifyListeners();
        throw StoreException(_storageError!);
      }

      final keptIds = kept.map((attachment) => attachment.id).toSet();
      for (final attachment in original.attachments) {
        if (!keptIds.contains(attachment.id)) {
          await store.deleteImage(attachment);
        }
      }
    } catch (error) {
      for (final attachment in imported) {
        await store.deleteImage(attachment);
      }
      if (error is StoreException) {
        rethrow;
      }
      throw StoreException(_friendlyError(error));
    }
  }

  Future<void> deleteNote(String noteId) async {
    final index = _notes.indexWhere((note) => note.id == noteId);
    if (index == -1) {
      return;
    }
    final removed = _notes.removeAt(index);
    _storageError = null;
    notifyListeners();

    try {
      await _persist();
    } catch (error) {
      _notes.insert(index, removed);
      _storageError = _friendlyError(error);
      notifyListeners();
      throw StoreException(_storageError!);
    }

    for (final attachment in removed.attachments) {
      await store.deleteImage(attachment);
    }
  }

  String attachmentPath(NoteAttachment attachment) =>
      store.resolveAttachmentPath(attachment);

  List<String> _resolveTagIdsForContent(String content, DateTime now) {
    final tagNames = extractTagNames(content);
    final byName = <String, NoteTag>{
      for (final tag in _tags) tag.name.toLowerCase(): tag,
    };
    final ids = <String>[];
    final seen = <String>{};

    for (final name in tagNames) {
      final clean = name.trim();
      if (clean.isEmpty) {
        continue;
      }
      final key = clean.toLowerCase();
      var tag = byName[key];
      if (tag == null) {
        tag = NoteTag(id: newId(), name: clean, createdAt: now);
        _tags.add(tag);
        byName[key] = tag;
      }
      if (seen.add(tag.id)) {
        ids.add(tag.id);
      }
    }
    return List<String>.unmodifiable(ids);
  }

  Future<void> _persist() {
    final notesSnapshot = List<Note>.unmodifiable(_notes);
    final tagsSnapshot = List<NoteTag>.unmodifiable(_tags);
    final operation = _saveTail.then(
      (_) => store.save(notesSnapshot, tagsSnapshot),
    );
    _saveTail = operation.catchError((Object _) {});
    return operation;
  }

  String _friendlyError(Object error) {
    if (error is StoreException) {
      return error.message;
    }
    return '本地保存失败，请稍后重试。';
  }

  bool _isSameLocalDay(DateTime a, DateTime b) {
    final localA = a.toLocal();
    final localB = b.toLocal();
    return localA.year == localB.year &&
        localA.month == localB.month &&
        localA.day == localB.day;
  }
}
