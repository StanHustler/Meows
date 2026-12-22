import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:meows/ui/editor/tag_autocomplete_menu.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  late Directory tempDir;
  late LocalStore store;
  late NotesController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meows-widget-test-');
    store = _InMemoryLocalStore(tempDir);
    controller = NotesController(store: store);
    await controller.initialize();
  });

  tearDown(() async {
    controller.dispose();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> pumpUi(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }

  Future<void> waitForNotes(WidgetTester tester, {required int count}) async {
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 100; attempt++) {
        if (controller.notes.length >= count) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      // Give the local JSON write and the composer's success callback time to
      // finish; fake-async pumps alone cannot advance real file I/O.
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('can compose and send a note from the main editor', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);

    expect(
      Theme.of(tester.element(find.byType(TextArea)))
          .typography
          .sans
          .fontFamily,
      'MiSans',
    );
    expect(find.text('全部笔记'), findsWidgets);
    expect(find.text('还没有笔记'), findsOneWidget);

    final sendButton = find.widgetWithText(PrimaryButton, '发送');
    expect(sendButton, findsOneWidget);
    expect(tester.widget<PrimaryButton>(sendButton).onPressed, isNull);

    await tester.enterText(find.byType(TextArea), '第一条想法');
    await tester.pump();
    expect(tester.widget<PrimaryButton>(sendButton).onPressed, isNotNull);

    await tester.tap(sendButton);
    await tester.pump();
    await waitForNotes(tester, count: 1);

    expect(controller.notes, hasLength(1));
    expect(controller.notes.single.content, '第一条想法');
    expect(find.text('还没有笔记'), findsNothing);
    expect(tester.widget<TextArea>(find.byType(TextArea)).controller!.text, '');
  });

  group('tag autocomplete', () {
    setUp(() async {
      await controller.addNote(content: '已有内容 #灵感', images: const []);
    });

    testWidgets('filters and inserts with the keyboard', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(MeowsApp(controller: controller));
      await pumpUi(tester);

      await tester.enterText(find.byType(TextArea), '新想法 #灵');
      await tester.pump();
      await tester.pump();

      expect(find.byType(TagAutocompleteMenu), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      final field = tester.widget<TextArea>(find.byType(TextArea));
      expect(field.controller!.text, contains('#灵感'));
      expect(find.byType(TagAutocompleteMenu), findsNothing);

      await tester.tap(find.widgetWithText(PrimaryButton, '发送'));
      await tester.pump();
      await waitForNotes(tester, count: 2);

      expect(controller.notes, hasLength(2));
      expect(controller.notes.first.content, '新想法 #灵感');
      expect(controller.notes.first.tagIds, hasLength(1));
    });
  });
}

class _InMemoryLocalStore extends LocalStore {
  _InMemoryLocalStore(Directory root) : super(root: root);

  @override
  Future<void> save(List<Note> notes, List<NoteTag> tags) async {}
}
