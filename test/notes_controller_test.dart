import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note_attachment.dart';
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
