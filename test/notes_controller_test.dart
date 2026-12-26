import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_attachment.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late LocalStore store;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meows-test-');
    store = LocalStore(root: tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<File> makeImage(String name) async {
    final file = File(p.join(tempDir.path, name));
    await file.writeAsBytes([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]);
    return file;
  }

  test('adds a note with a tag and image, then reloads it', () async {
    final controller = NotesController(store: store);
    await controller.initialize();
    final image = await makeImage('sample.png');

    final note = await controller.addNote(
      content: '第一条想法 #灵感',
      images: [ImageInput(sourcePath: image.path, fileName: 'sample.png')],
    );

    expect(controller.notes, hasLength(1));
    expect(controller.tags.map((tag) => tag.name), ['灵感']);
    expect(note.attachments, hasLength(1));
    expect(await File(store.dataFile.path).exists(), isTrue);
    expect((await File(store.dataFile.path).readAsString()).isNotEmpty, isTrue);

    final json = jsonDecode(await store.dataFile.readAsString());
    expect(json['schemaVersion'], 1);
    expect((json['notes'] as List), hasLength(1));

    final reloaded = NotesController(store: store);
    await reloaded.initialize();
    expect(reloaded.notes, hasLength(1));
    expect(reloaded.notes.first.content, '第一条想法 #灵感');
    expect(reloaded.notes.first.attachments, hasLength(1));
    expect(
      File(reloaded.attachmentPath(reloaded.notes.first.attachments.first))
          .existsSync(),
      isTrue,
    );
  });

  test('updates a note, removes tags and deletes unused images', () async {
    final controller = NotesController(store: store);
    await controller.initialize();
    final image = await makeImage('photo.png');

    final note = await controller.addNote(
      content: '旧内容 #旧标签',
      images: [ImageInput(sourcePath: image.path, fileName: 'photo.png')],
    );
    final oldAttachment = note.attachments.single;
    final oldPath = controller.attachmentPath(oldAttachment);

    await controller.updateNote(
      noteId: note.id,
      content: '新内容 #新标签',
      retainedAttachments: const [],
      newImages: const [],
    );

    expect(controller.notes.single.content, '新内容 #新标签');
    expect(controller.notes.single.attachments, isEmpty);
    expect(controller.tagNamesFor(controller.notes.single), ['新标签']);
    expect(File(oldPath).existsSync(), isFalse);

    final reloaded = NotesController(store: store);
    await reloaded.initialize();
    expect(reloaded.notes.single.content, '新内容 #新标签');
    expect(reloaded.notes.single.attachments, isEmpty);
  });

  test('delete removes a note and its image from disk', () async {
    final controller = NotesController(store: store);
    await controller.initialize();
    final image = await makeImage('remove.jpg');

    final note = await controller.addNote(
      content: '会被删除',
      images: [ImageInput(sourcePath: image.path, fileName: 'remove.jpg')],
    );
    final imagePath = controller.attachmentPath(note.attachments.single);

    await controller.deleteNote(note.id);

    expect(controller.notes, isEmpty);
    expect(File(imagePath).existsSync(), isFalse);

    final reloaded = NotesController(store: store);
    await reloaded.initialize();
    expect(reloaded.notes, isEmpty);
  });

  test('a new note clears a filter that would hide it', () async {
    final controller = NotesController(store: store);
    await controller.initialize();

    await controller.addNote(content: '甲 #工作', images: const []);
    await controller.addNote(content: '乙 #生活', images: const []);
    final workTag = controller.tags.firstWhere((tag) => tag.name == '工作');
    controller.selectTag(workTag.id);
    expect(controller.visibleNotes, hasLength(1));

    await controller.addNote(content: '丙 #随手', images: const []);
    expect(controller.selectedTagId, isNull);
    expect(controller.visibleNotes, hasLength(3));
  });

  test(
    'search matches note text and combines with tag and day filters',
    () async {
      final controller = NotesController(store: store);
      await controller.initialize();

      await controller.addNote(content: '项目计划 #工作', images: const []);
      await controller.addNote(content: '周末散步 #生活', images: const []);
      await controller.addNote(content: '整理灵感 #工作', images: const []);

      controller.setSearchQuery(' 计划 ');
      expect(controller.searchQuery, '计划');
      expect(controller.visibleNotes.map((note) => note.content).toList(), [
        '项目计划 #工作',
      ]);

      controller.setSearchQuery('工作');
      expect(controller.visibleNotes.map((note) => note.content).toSet(), {
        '项目计划 #工作',
        '整理灵感 #工作',
      });

      final lifeTag = controller.tags.firstWhere((tag) => tag.name == '生活');
      controller.selectTag(lifeTag.id);
      expect(controller.visibleNotes, isEmpty);
      expect(controller.hasActiveFilter, isTrue);

      controller.clearSearch();
      expect(controller.searchQuery, isEmpty);
      expect(controller.visibleNotes.map((note) => note.content).toList(), [
        '周末散步 #生活',
      ]);

      controller.selectAllNotes();
      controller.selectDay(DateTime.now());
      expect(controller.visibleNotes, hasLength(3));

      controller.setSearchQuery('周末');
      expect(controller.visibleNotes.map((note) => note.content).toList(), [
        '周末散步 #生活',
      ]);
    },
  );

  test(
    'time range and content filters combine with tag scope and search',
    () async {
      final now = DateTime.now();
      DateTime dayAt(int offset, int hour) =>
          DateTime(now.year, now.month, now.day + offset, hour);
      const imageAttachment = NoteAttachment(
        id: 'image-attachment',
        relativePath: 'images/image-attachment.png',
        fileName: 'image-attachment.png',
        sizeBytes: 1,
      );
      const oldestAttachment = NoteAttachment(
        id: 'oldest-attachment',
        relativePath: 'images/oldest-attachment.png',
        fileName: 'oldest-attachment.png',
        sizeBytes: 1,
      );
      final workTag = NoteTag(
        id: 'tag-work',
        name: '工作',
        createdAt: dayAt(-40, 8),
      );
      final lifeTag = NoteTag(
        id: 'tag-life',
        name: '生活',
        createdAt: dayAt(-40, 8),
      );
      await store.save(
        [
          Note(
            id: 'today-image',
            content: '今天的图片 #工作',
            tagIds: const ['tag-work'],
            attachments: const [imageAttachment],
            createdAt: dayAt(0, 9),
            updatedAt: dayAt(0, 9),
          ),
          Note(
            id: 'today-link',
            content: '今天的链接 [文档](https://docs.flutter.dev) #工作',
            tagIds: const ['tag-work'],
            attachments: const [],
            createdAt: dayAt(0, 8),
            updatedAt: dayAt(0, 8),
          ),
          Note(
            id: 'recent-plain',
            content: '三天前的普通笔记 #生活',
            tagIds: const ['tag-life'],
            attachments: const [],
            createdAt: dayAt(-3, 10),
            updatedAt: dayAt(-3, 10),
          ),
          Note(
            id: 'older-link',
            content: '二十天前的裸链接 https://example.com #生活',
            tagIds: const ['tag-life'],
            attachments: const [],
            createdAt: dayAt(-20, 10),
            updatedAt: dayAt(-20, 10),
          ),
          Note(
            id: 'oldest-image',
            content: '四十天前的图片 #工作',
            tagIds: const ['tag-work'],
            attachments: const [oldestAttachment],
            createdAt: dayAt(-40, 10),
            updatedAt: dayAt(-40, 10),
          ),
        ],
        [workTag, lifeTag],
      );

      final controller = NotesController(store: store);
      await controller.initialize();
      expect(controller.visibleNotes, hasLength(5));

      controller.selectTag('tag-work');
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'today-link',
        'oldest-image',
      });

      controller.setSearchQuery('链接');
      expect(controller.visibleNotes.map((note) => note.id), ['today-link']);
      controller.clearSearch();

      controller.setTimeRange(NoteTimeRange.today);
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'today-link',
      });
      controller.setTimeRange(NoteTimeRange.last7Days);
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'today-link',
      });

      controller.selectAllNotes();
      expect(controller.selectedTagId, isNull);
      expect(controller.timeRange, NoteTimeRange.all);
      controller.setTimeRange(NoteTimeRange.last7Days);
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'today-link',
        'recent-plain',
      });
      controller.setTimeRange(NoteTimeRange.last30Days);
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'today-link',
        'recent-plain',
        'older-link',
      });
      controller.setTimeRange(NoteTimeRange.today);
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'today-link',
      });

      controller.clearFilterPanelFilters();
      expect(controller.hasFilterPanelFilters, isFalse);
      expect(controller.visibleNotes, hasLength(5));

      controller.toggleContentFilter(NoteContentFilter.images);
      expect(controller.contentFilters, {NoteContentFilter.images});
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'oldest-image',
      });

      controller.toggleContentFilter(NoteContentFilter.links);
      expect(controller.contentFilters, {
        NoteContentFilter.images,
        NoteContentFilter.links,
      });
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'today-link',
        'older-link',
        'oldest-image',
      });

      controller.toggleContentFilter(NoteContentFilter.images);
      expect(controller.contentFilters, {NoteContentFilter.links});
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-link',
        'older-link',
      });

      controller.toggleContentFilter(NoteContentFilter.links);
      expect(controller.contentFilters, isEmpty);
      expect(controller.visibleNotes, hasLength(5));

      controller.selectTag('tag-work');
      controller.toggleContentFilter(NoteContentFilter.links);
      controller.setTimeRange(NoteTimeRange.today);
      controller.setSearchQuery('今天');
      expect(controller.visibleNotes.map((note) => note.id), ['today-link']);
      expect(controller.hasFilterPanelFilters, isTrue);
      expect(controller.hasActiveFilter, isTrue);

      controller.clearFilterPanelFilters();
      expect(controller.timeRange, NoteTimeRange.all);
      expect(controller.contentFilters, isEmpty);
      expect(controller.selectedTagId, 'tag-work');
      expect(controller.searchQuery, '今天');
      expect(controller.visibleNotes.map((note) => note.id).toSet(), {
        'today-image',
        'today-link',
      });

      controller.clearSearch();
      controller.toggleContentFilter(NoteContentFilter.images);
      controller.selectAllNotes();
      expect(controller.selectedTagId, isNull);
      expect(controller.hasFilterPanelFilters, isFalse);
      expect(controller.hasActiveFilter, isFalse);
      expect(controller.visibleNotes, hasLength(5));
    },
  );

  test('rejects an entirely empty note', () async {
    final controller = NotesController(store: store);
    await controller.initialize();

    await expectLater(
      controller.addNote(content: '   ', images: const []),
      throwsA(isA<StoreException>()),
    );
  });

  test('rejects unsupported images before writing a note', () async {
    final controller = NotesController(store: store);
    await controller.initialize();
    final invalid = await makeImage('note.txt');

    await expectLater(
      controller.addNote(
        content: '带附件',
        images: [ImageInput(sourcePath: invalid.path, fileName: 'note.txt')],
      ),
      throwsA(isA<StoreException>()),
    );
    expect(controller.notes, isEmpty);
  });
}
