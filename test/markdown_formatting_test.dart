import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meows/ui/editor/markdown_formatting.dart';

void main() {
  group('MarkdownFormatting', () {
    test('wraps a selection and keeps it selected', () {
      final controller = TextEditingController(text: 'hello world')
        ..selection = const TextSelection(baseOffset: 0, extentOffset: 5);

      MarkdownFormatting.bold(controller);

      expect(controller.text, '**hello** world');
      expect(controller.selection.start, 2);
      expect(controller.selection.end, 7);
      controller.dispose();
    });

    test('inserts a pair and places the caret between markers', () {
      final controller = TextEditingController(text: 'note')
        ..selection = const TextSelection.collapsed(offset: 4);

      MarkdownFormatting.italic(controller);

      expect(controller.text, 'note**');
      expect(controller.selection.baseOffset, 5);
      controller.dispose();
    });

    test('creates a link and selects the url placeholder', () {
      final controller = TextEditingController(text: 'OpenAI')
        ..selection = const TextSelection(baseOffset: 0, extentOffset: 6);

      MarkdownFormatting.link(controller);

      expect(controller.text, '[OpenAI](url)');
      expect(controller.selection.textInside(controller.text), 'url');
      controller.dispose();
    });

    test('toggles a bullet list on selected lines', () {
      final controller = TextEditingController(text: 'one\ntwo')
        ..selection = const TextSelection(baseOffset: 0, extentOffset: 7);

      MarkdownFormatting.bulletList(controller);
      expect(controller.text, '- one\n- two');

      MarkdownFormatting.bulletList(controller);
      expect(controller.text, 'one\ntwo');
      controller.dispose();
    });

    test('numbers multiple selected lines', () {
      final controller = TextEditingController(text: 'first\nsecond')
        ..selection = const TextSelection(baseOffset: 0, extentOffset: 12);

      MarkdownFormatting.numberedList(controller);

      expect(controller.text, '1. first\n2. second');
      controller.dispose();
    });
  });
}
