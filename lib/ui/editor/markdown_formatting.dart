import 'package:flutter/widgets.dart';

/// Selection-aware Markdown editing operations used by the toolbar and
/// keyboard shortcuts.
abstract final class MarkdownFormatting {
  static void bold(TextEditingController controller) =>
      _wrap(controller, '**', '**');

  static void italic(TextEditingController controller) =>
      _wrap(controller, '*', '*');

  static void strikethrough(TextEditingController controller) =>
      _wrap(controller, '~~', '~~');

  static void inlineCode(TextEditingController controller) =>
      _wrap(controller, '`', '`');

  static void link(TextEditingController controller) {
    final value = controller.value;
    final selection = _normalizedSelection(value);
    final selected = selection.isCollapsed
        ? ''
        : selection.textInside(value.text);
    final label = selected.isEmpty ? '链接文字' : selected;
    final replacement = '[$label](url)';
    final start = selection.start;
    final urlOffset = replacement.indexOf('](', 1) + 2;
    final urlEnd = urlOffset + 3;
    final newText = value.text.replaceRange(
      selection.start,
      selection.end,
      replacement,
    );
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection(
        baseOffset: start + urlOffset,
        extentOffset: start + urlEnd,
      ),
    );
  }

  static void bulletList(TextEditingController controller) =>
      _applyLinePrefix(controller, _LinePrefix.bullet);

  static void numberedList(TextEditingController controller) =>
      _applyLinePrefix(controller, _LinePrefix.numbered);

  static void quote(TextEditingController controller) =>
      _applyLinePrefix(controller, _LinePrefix.quote);

  static void _wrap(
    TextEditingController controller,
    String left,
    String right,
  ) {
    final value = controller.value;
    final selection = _normalizedSelection(value);
    final selected = selection.textInside(value.text);

    if (!selection.isCollapsed &&
        selection.start >= left.length &&
        selection.end + right.length <= value.text.length &&
        value.text.substring(selection.start - left.length, selection.start) ==
            left &&
        value.text.substring(selection.end, selection.end + right.length) ==
            right) {
      final newText = value.text
          .replaceRange(selection.end, selection.end + right.length, '')
          .replaceRange(selection.start - left.length, selection.start, '');
      controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: selection.start - left.length,
          extentOffset: selection.end - left.length,
        ),
      );
      return;
    }

    final newText = value.text.replaceRange(
      selection.start,
      selection.end,
      '$left$selected$right',
    );
    final newSelection = selection.isCollapsed
        ? TextSelection.collapsed(offset: selection.start + left.length)
        : TextSelection(
            baseOffset: selection.start + left.length,
            extentOffset: selection.end + left.length,
          );
    controller.value = TextEditingValue(text: newText, selection: newSelection);
  }

  static void _applyLinePrefix(
    TextEditingController controller,
    _LinePrefix prefix,
  ) {
    final value = controller.value;
    final text = value.text;
    final selection = _normalizedSelection(value);

    var blockStart = selection.start == 0
        ? 0
        : text.lastIndexOf('\n', selection.start - 1) + 1;
    var blockEnd = text.indexOf('\n', selection.end);
    if (blockEnd == -1) {
      blockEnd = text.length;
    }

    final block = text.substring(blockStart, blockEnd);
    final lines = block.split('\n');
    final nonEmptyLines = lines
        .where((line) => line.trim().isNotEmpty)
        .toList();
    final sourceLines = nonEmptyLines.isEmpty ? [''] : nonEmptyLines;

    final patterns = switch (prefix) {
      _LinePrefix.bullet => RegExp(r'^\s*[-*+]\s+'),
      _LinePrefix.numbered => RegExp(r'^\s*\d+[.)]\s+'),
      _LinePrefix.quote => RegExp(r'^\s*>\s?'),
    };
    final allPrefixed = sourceLines.every(patterns.hasMatch);
    final resultLines = <String>[];
    var count = 0;
    for (final line in lines) {
      if (line.trim().isEmpty) {
        resultLines.add(line);
        continue;
      }
      if (allPrefixed) {
        resultLines.add(line.replaceFirst(patterns, ''));
      } else {
        count++;
        final stripped = line.replaceFirst(
          RegExp(r'^\s*(?:>\s?|[-*+]\s+|\d+[.)]\s+)'),
          '',
        );
        final marker = switch (prefix) {
          _LinePrefix.bullet => '- ',
          _LinePrefix.numbered => '$count. ',
          _LinePrefix.quote => '> ',
        };
        resultLines.add('$marker$stripped');
      }
    }

    final replacement = resultLines.join('\n');
    final newText = text.replaceRange(blockStart, blockEnd, replacement);
    final caretBase = selection.isCollapsed
        ? (blockStart + (selection.start - blockStart).clamp(0, block.length))
        : blockStart;
    var newCaret = caretBase;
    if (selection.isCollapsed) {
      final currentLine = selection.start - blockStart;
      final delta = replacement.length - block.length;
      newCaret = (caretBase + delta).clamp(
        blockStart,
        blockStart + replacement.length,
      );
      if (currentLine == 0 && allPrefixed) {
        newCaret = caretBase;
      }
    }

    controller.value = TextEditingValue(
      text: newText,
      selection: selection.isCollapsed
          ? TextSelection.collapsed(offset: newCaret)
          : TextSelection(
              baseOffset: blockStart,
              extentOffset: blockStart + replacement.length,
            ),
    );
  }

  static TextSelection _normalizedSelection(TextEditingValue value) {
    final selection = value.selection;
    if (!selection.isValid) {
      return TextSelection.collapsed(offset: value.text.length);
    }
    final lower = selection.start < 0 ? 0 : selection.start;
    final upper = selection.end < 0 ? 0 : selection.end;
    return TextSelection(
      baseOffset: lower.clamp(0, value.text.length),
      extentOffset: upper.clamp(0, value.text.length),
    );
  }
}

enum _LinePrefix { bullet, numbered, quote }
