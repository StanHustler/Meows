import 'package:flutter/widgets.dart' show TextSelection;
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/ui/editor/markdown_quill_bridge.dart';

Finder richEditorFinder({Finder? scope}) {
  return scope == null
      ? find.byType(QuillEditor)
      : find.descendant(of: scope, matching: find.byType(QuillEditor));
}

QuillController richEditorController(WidgetTester tester, {Finder? scope}) {
  return tester.widget<QuillEditor>(richEditorFinder(scope: scope)).controller;
}

/// Replaces the rich editor's document with [markdown] and places the caret
/// at the end, matching what a user sees after loading an existing note.
Future<void> enterRichMarkdown(
  WidgetTester tester,
  String markdown, {
  Finder? scope,
  bool focus = true,
}) async {
  final editor = richEditorFinder(scope: scope);
  if (focus) {
    await tester.tap(editor);
    await tester.pump();
  }
  final controller = tester.widget<QuillEditor>(editor).controller;
  final document = markdownToDocument(markdown);
  controller.document = document;
  final plain = document.toPlainText();
  controller.updateSelection(
    TextSelection.collapsed(offset: plain.isEmpty ? 0 : plain.length - 1),
    ChangeSource.local,
  );
  await tester.pump();
}

String plainTextOf(WidgetTester tester, {Finder? scope}) {
  return richEditorController(tester, scope: scope).document.toPlainText();
}

bool documentHasAttribute(
  QuillController controller,
  String text,
  String attribute,
) {
  return controller.document.toDelta().toJson().any((op) {
    final insert = op['insert'];
    final attributes = op['attributes'];
    return insert is String &&
        insert.contains(text) &&
        attributes is Map &&
        attributes.containsKey(attribute);
  });
}
