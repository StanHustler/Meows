import 'package:flutter/gestures.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'inline_markdown.dart';

/// Read-only lightweight Markdown renderer.
///
/// This intentionally supports only the small subset of syntax exposed by the
/// editor instead of attempting to be a complete Markdown implementation.
class MarkdownView extends StatefulWidget {
  const MarkdownView({
    super.key,
    required this.text,
    this.onLinkTap,
    this.onTagTap,
    this.textStyle,
  });

  final String text;
  final ValueChanged<String>? onLinkTap;
  final ValueChanged<String>? onTagTap;
  final TextStyle? textStyle;

  @override
  State<MarkdownView> createState() => _MarkdownViewState();
}

class _MarkdownViewState extends State<MarkdownView> {
  final List<TapGestureRecognizer> _recognizers = [];

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.text.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    _disposeRecognizers();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final baseStyle =
        widget.textStyle ??
        theme.typography.p.copyWith(color: colors.foreground, height: 1.65);
    final codeStyle = theme.typography.inlineCode.copyWith(
      backgroundColor: colors.muted,
      color: colors.foreground,
      fontSize: (baseStyle.fontSize ?? 16) - 1,
      height: 1.45,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final blocks = _parseBlocks(widget.text);
    final widgets = <Widget>[];
    for (var index = 0; index < blocks.length; index++) {
      final block = blocks[index];
      final isLast = index == blocks.length - 1;
      widgets.add(
        Padding(
          padding: EdgeInsets.only(bottom: isLast ? 0 : block.bottomSpacing),
          child: _buildBlock(block, baseStyle, colors, codeStyle),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: widgets,
    );
  }

  Widget _buildBlock(
    _MarkdownBlock block,
    TextStyle baseStyle,
    ColorScheme colors,
    TextStyle codeStyle,
  ) {
    switch (block.type) {
      case _BlockType.paragraph:
        return Text.rich(
          TextSpan(
            children: _spansForLines(block.lines, baseStyle, colors, codeStyle),
          ),
        );
      case _BlockType.quote:
        return Container(
          padding: const EdgeInsets.fromLTRB(12, 2, 2, 2),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: colors.border, width: 2)),
          ),
          child: Text.rich(
            TextSpan(
              children: _spansForLines(
                block.lines,
                baseStyle.copyWith(
                  color: colors.mutedForeground,
                  fontStyle: FontStyle.italic,
                ),
                colors,
                codeStyle,
              ),
            ),
          ),
        );
      case _BlockType.bulletList:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < block.lines.length; index++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: index == block.lines.length - 1 ? 0 : 5,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          '•',
                          style: baseStyle.copyWith(
                            color: colors.mutedForeground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: _inline(
                            block.lines[index],
                            baseStyle,
                            colors,
                            codeStyle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case _BlockType.numberedList:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < block.lines.length; index++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: index == block.lines.length - 1 ? 0 : 5,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 28,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          '${index + 1}.',
                          style: baseStyle.copyWith(
                            color: colors.mutedForeground,
                            fontSize: (baseStyle.fontSize ?? 16) - 2,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: _inline(
                            block.lines[index],
                            baseStyle,
                            colors,
                            codeStyle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
    }
  }

  List<InlineSpan> _spansForLines(
    List<String> lines,
    TextStyle baseStyle,
    ColorScheme colors,
    TextStyle codeStyle,
  ) {
    final spans = <InlineSpan>[];
    for (var index = 0; index < lines.length; index++) {
      if (index > 0) {
        spans.add(TextSpan(text: '\n', style: baseStyle));
      }
      spans.addAll(_inline(lines[index], baseStyle, colors, codeStyle));
    }
    return spans;
  }

  List<InlineSpan> _inline(
    String line,
    TextStyle baseStyle,
    ColorScheme colors,
    TextStyle codeStyle,
  ) {
    return buildInlineSpans(
      line,
      baseStyle: baseStyle,
      colorScheme: colors,
      inlineCodeStyle: codeStyle,
      onLinkTap: widget.onLinkTap,
      onTagTap: widget.onTagTap,
      recognizers: _recognizers,
    );
  }

  List<_MarkdownBlock> _parseBlocks(String source) {
    final normalized = source.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = normalized.split('\n');
    final blocks = <_MarkdownBlock>[];
    var index = 0;

    bool isBlockStart(String line) {
      final trimmed = line.trim();
      return trimmed.isEmpty ||
          _quotePattern.hasMatch(line) ||
          _bulletPattern.hasMatch(line) ||
          _numberedPattern.hasMatch(line);
    }

    while (index < lines.length) {
      final line = lines[index];
      if (line.trim().isEmpty) {
        index++;
        continue;
      }

      if (_quotePattern.hasMatch(line)) {
        final quoteLines = <String>[];
        while (index < lines.length && _quotePattern.hasMatch(lines[index])) {
          quoteLines.add(
            lines[index].replaceFirst(_quotePattern, '').trimRight(),
          );
          index++;
        }
        blocks.add(_MarkdownBlock(_BlockType.quote, quoteLines));
        continue;
      }

      final bullet = _bulletPattern.firstMatch(line);
      if (bullet != null) {
        final items = <String>[];
        while (index < lines.length) {
          final match = _bulletPattern.firstMatch(lines[index]);
          if (match == null) {
            break;
          }
          items.add(lines[index].substring(match.end).trimRight());
          index++;
        }
        blocks.add(_MarkdownBlock(_BlockType.bulletList, items));
        continue;
      }

      final numbered = _numberedPattern.firstMatch(line);
      if (numbered != null) {
        final items = <String>[];
        while (index < lines.length) {
          final match = _numberedPattern.firstMatch(lines[index]);
          if (match == null) {
            break;
          }
          items.add(lines[index].substring(match.end).trimRight());
          index++;
        }
        blocks.add(_MarkdownBlock(_BlockType.numberedList, items));
        continue;
      }

      final paragraphLines = <String>[];
      while (index < lines.length &&
          lines[index].trim().isNotEmpty &&
          !(paragraphLines.isNotEmpty && isBlockStart(lines[index]))) {
        paragraphLines.add(lines[index].trimRight());
        index++;
      }
      blocks.add(_MarkdownBlock(_BlockType.paragraph, paragraphLines));
    }
    return blocks;
  }
}

final RegExp _quotePattern = RegExp(r'^\s*>\s?');
final RegExp _bulletPattern = RegExp(r'^\s*[-*+]\s+');
final RegExp _numberedPattern = RegExp(r'^\s*\d+[.)]\s+');

enum _BlockType { paragraph, quote, bulletList, numberedList }

class _MarkdownBlock {
  const _MarkdownBlock(this.type, this.lines);

  final _BlockType type;
  final List<String> lines;

  double get bottomSpacing => switch (type) {
    _BlockType.paragraph => 11,
    _BlockType.quote => 13,
    _BlockType.bulletList => 11,
    _BlockType.numberedList => 11,
  };
}
