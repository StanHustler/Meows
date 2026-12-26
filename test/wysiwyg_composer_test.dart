// ignore_for_file: experimental_member_use

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/app.dart';
import 'package:meows/data/local_store.dart';
import 'package:meows/models/note.dart';
import 'package:meows/models/note_tag.dart';
import 'package:meows/state/notes_controller.dart';
import 'package:meows/ui/editor/markdown_quill_bridge.dart';
import 'package:meows/ui/editor/tag_autocomplete_menu.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'wysiwyg_test_helpers.dart';

void main() {
  late Directory tempDir;
  late NotesController controller;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meows-wysiwyg-test-');
    controller = NotesController(store: _InMemoryLocalStore(tempDir));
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

  Future<void> waitForNote(WidgetTester tester) async {
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 100; attempt++) {
        if (controller.notes.isNotEmpty) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> openComposer(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MeowsApp(controller: controller));
    await pumpUi(tester);
  }

  testWidgets('markdown loads as rich text and toolbar bold saves markdown', (
    tester,
  ) async {
    await openComposer(tester);

    await enterRichMarkdown(tester, 'hello **world**');
    final editor = richEditorController(tester);
    expect(plainTextOf(tester), 'hello world\n');
    expect(find.textContaining('**'), findsNothing);
    expect(documentHasAttribute(editor, 'world', 'bold'), isTrue);

    // Select "world" and make it bold from the toolbar.
    editor.updateSelection(
      const TextSelection(baseOffset: 6, extentOffset: 11),
      ChangeSource.local,
    );
    await tester.pump();
    expect(documentToMarkdown(editor.document), 'hello **world**');
    await tester.tap(find.byIcon(LucideIcons.bold));
    await tester.pump();
    expect(documentToMarkdown(editor.document), 'hello world');
    await tester.tap(find.byIcon(LucideIcons.bold));
    await tester.pump();
    expect(documentToMarkdown(editor.document), 'hello **world**');

    await tester.tap(find.widgetWithText(PrimaryButton, '发送'));
    await tester.pump();
    await waitForNote(tester);

    expect(controller.notes, hasLength(1));
    expect(controller.notes.single.content, 'hello **world**');
  });

  testWidgets('ctrl+B formats the selection and ctrl+enter sends', (
    tester,
  ) async {
    await openComposer(tester);
    await enterRichMarkdown(tester, '快捷键');
    final editor = richEditorController(tester);
    editor.updateSelection(
      const TextSelection(baseOffset: 0, extentOffset: 3),
      ChangeSource.local,
    );
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    expect(documentHasAttribute(editor, '快捷键', 'bold'), isTrue);
    expect(documentToMarkdown(editor.document), '**快捷键**');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    await waitForNote(tester);

    expect(controller.notes, hasLength(1));
    expect(controller.notes.single.content, '**快捷键**');
  });

  testWidgets('toolbar link flow applies a link attribute', (tester) async {
    await openComposer(tester);
    await enterRichMarkdown(tester, 'OpenAI');
    final editor = richEditorController(tester);
    editor.updateSelection(
      const TextSelection(baseOffset: 0, extentOffset: 6),
      ChangeSource.local,
    );
    await tester.pump();

    await tester.tap(find.byIcon(LucideIcons.link));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('编辑链接'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'https://openai.com',
    );
    await tester.tap(find.widgetWithText(PrimaryButton, '确定'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('编辑链接'), findsNothing);
    expect(documentToMarkdown(editor.document), '[OpenAI](https://openai.com)');
  });

  testWidgets('tag suggestions stay clickable inside the rich editor', (
    tester,
  ) async {
    await tester.runAsync(
      () => controller.addNote(content: '已有 #灵感', images: const []),
    );
    await openComposer(tester);
    await enterRichMarkdown(tester, '新想法 #灵');
    await tester.pump();
    await tester.pump();

    expect(find.byType(TagAutocompleteMenu), findsOneWidget);
    final suggestion = find.descendant(
      of: find.byType(TagAutocompleteMenu),
      matching: find.text('灵感'),
    );
    await tester.tap(suggestion);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(plainTextOf(tester), contains('#灵感'));
    expect(find.byType(TagAutocompleteMenu), findsNothing);
  });

  testWidgets('placeholder uses the same text size as note content', (
    tester,
  ) async {
    await openComposer(tester);

    final theme = Theme.of(tester.element(richEditorFinder()));
    final styles = tester
        .widget<QuillEditor>(richEditorFinder())
        .config
        .customStyles!;
    final noteFontSize = theme.typography.p.fontSize;
    expect(styles.paragraph!.style.fontSize, noteFontSize);
    expect(styles.placeHolder!.style.fontSize, noteFontSize);

    final renderedPlaceholder = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText().contains('记下此刻'),
      ),
    );
    expect(renderedPlaceholder.text.style?.fontSize, noteFontSize);
  });

  testWidgets('system clipboard paste skips rich HTML conversion', (
    tester,
  ) async {
    await openComposer(tester);

    final editor = richEditorController(tester);
    final clipboardConfig = editor.config.clipboardConfig;
    expect(clipboardConfig, isNotNull);
    expect(clipboardConfig!.enableExternalRichPaste, isFalse);
  });
}

class _InMemoryLocalStore extends LocalStore {
  _InMemoryLocalStore(Directory root) : super(root: root);

  @override
  Future<void> save(List<Note> notes, List<NoteTag> tags) async {}
}
