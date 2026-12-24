import 'package:flutter/widgets.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/ui/editor/markdown_quill_bridge.dart';
import 'package:meows/ui/editor/rich_markdown_formatting.dart';

QuillController _editor(String markdown, {TextSelection? selection}) {
  final document = markdownToDocument(markdown);
  return QuillController(
    document: document,
    selection:
        selection ??
        TextSelection.collapsed(offset: document.toPlainText().length - 1),
  );
}

bool _hasAttribute(Document document, String text, String attribute) {
  return document.toDelta().toJson().any((op) {
    final insert = op['insert'];
    final attributes = op['attributes'];
    return insert is String &&
        insert.contains(text) &&
        attributes is Map &&
        attributes.containsKey(attribute);
  });
}

void main() {
  group('markdown <-> Quill document', () {
    test('loads markdown as rich text without showing syntax markers', () {
      final document = markdownToDocument(
        '普通 #标签 **粗体** 和 *斜体* ~~删除~~ `代码` [链接](https://example.com)',
      );
      final plain = document.toPlainText();

      expect(plain, contains('#标签'));
      expect(plain, isNot(contains('**')));
      expect(plain, isNot(contains('~~')));
      expect(plain, isNot(contains('`')));
      expect(plain, isNot(contains('](')));
      expect(_hasAttribute(document, '粗体', 'bold'), isTrue);
      expect(_hasAttribute(document, '斜体', 'italic'), isTrue);
      expect(_hasAttribute(document, '删除', 'strike'), isTrue);
      expect(_hasAttribute(document, '代码', 'code'), isTrue);
      expect(_hasAttribute(document, '链接', 'link'), isTrue);
    });

    test('saves rich text back to markdown and keeps hashtags intact', () {
      final document = markdownToDocument('想法 #灵感 **粗体** 和 *斜体*');
      final markdown = documentToMarkdown(document);

      expect(markdown, contains('#灵感'));
      expect(markdown, isNot(contains(r'\#')));
      expect(markdown, contains('**粗体**'));
      expect(markdown, contains('斜体'));
      expect(markdown, isNot(contains('**斜体**')));
    });

    test('empty documents serialize to empty text', () {
      expect(documentToMarkdown(Document()), '');
      expect(documentToMarkdown(markdownToDocument('   \n')), '');
    });

    test('lists and blockquotes survive a round trip', () {
      final document = markdownToDocument(
        '- 第一项\n- 第二项\n\n> 引用文字\n\n1. 有序\n2. 第二',
      );
      final markdown = documentToMarkdown(document);

      expect(markdown, contains('- 第一项'));
      expect(markdown, contains('- 第二项'));
      expect(markdown, contains('> 引用文字'));
      expect(markdown, contains('1. 有序'));
      expect(markdown, contains('2. 第二'));
    });
  });

  group('RichMarkdownFormatting', () {
    test('toggles bold on a selection', () {
      final controller = _editor(
        'hello world',
        selection: const TextSelection(baseOffset: 0, extentOffset: 5),
      );
      addTearDown(controller.dispose);

      RichMarkdownFormatting.bold(controller);
      expect(documentToMarkdown(controller.document), '**hello** world');
      expect(
        RichMarkdownFormatting.isActive(controller, Attribute.bold),
        isTrue,
      );

      RichMarkdownFormatting.bold(controller);
      expect(documentToMarkdown(controller.document), 'hello world');
    });

    test('toggles italic, strikethrough and inline code', () {
      final controller = _editor(
        'hello',
        selection: const TextSelection(baseOffset: 0, extentOffset: 5),
      );
      addTearDown(controller.dispose);

      RichMarkdownFormatting.italic(controller);
      expect(documentToMarkdown(controller.document), contains('hello'));
      expect(_hasAttribute(controller.document, 'hello', 'italic'), isTrue);
      RichMarkdownFormatting.italic(controller);
      RichMarkdownFormatting.strikethrough(controller);
      expect(_hasAttribute(controller.document, 'hello', 'strike'), isTrue);
      RichMarkdownFormatting.strikethrough(controller);
      RichMarkdownFormatting.inlineCode(controller);
      expect(_hasAttribute(controller.document, 'hello', 'code'), isTrue);
    });

    test('toggles bullet, numbered and quote blocks', () {
      final controller = _editor(
        'one\ntwo',
        selection: const TextSelection(baseOffset: 0, extentOffset: 7),
      );
      addTearDown(controller.dispose);

      RichMarkdownFormatting.bulletList(controller);
      var markdown = documentToMarkdown(controller.document);
      expect(markdown, contains('- one'));
      expect(markdown, contains('- two'));

      RichMarkdownFormatting.quote(controller);
      markdown = documentToMarkdown(controller.document);
      expect(markdown, contains('> one'));
      expect(markdown, contains('> two'));
      expect(markdown, isNot(contains('- one')));

      RichMarkdownFormatting.quote(controller);
      RichMarkdownFormatting.numberedList(controller);
      markdown = documentToMarkdown(controller.document);
      expect(markdown, contains('1. one'));
      expect(markdown, contains('2. two'));

      RichMarkdownFormatting.numberedList(controller);
      markdown = documentToMarkdown(controller.document);
      expect(markdown, isNot(contains('1. one')));
      expect(markdown, contains('one'));
      expect(markdown, contains('two'));
    });

    test('applies a link to selected text', () {
      final controller = _editor(
        'OpenAI',
        selection: const TextSelection(baseOffset: 0, extentOffset: 6),
      );
      addTearDown(controller.dispose);

      RichMarkdownFormatting.applyLink(
        controller,
        selection: const TextSelection(baseOffset: 0, extentOffset: 6),
        url: 'https://openai.com',
      );

      expect(
        documentToMarkdown(controller.document),
        '[OpenAI](https://openai.com)',
      );
    });

    test('inserts a selected link label for a collapsed selection', () {
      final controller = _editor(
        'hello',
        selection: const TextSelection.collapsed(offset: 5),
      );
      addTearDown(controller.dispose);

      RichMarkdownFormatting.applyLink(
        controller,
        selection: const TextSelection.collapsed(offset: 5),
        url: 'https://example.com',
      );

      expect(controller.document.toPlainText(), contains('hello链接文字'));
      expect(
        controller.selection.textInside(controller.document.toPlainText()),
        '链接文字',
      );
      expect(
        documentToMarkdown(controller.document),
        contains('[链接文字](https://example.com)'),
      );
    });
  });
}
