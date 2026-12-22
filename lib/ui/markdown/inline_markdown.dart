import 'package:flutter/gestures.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../utils/tag_parser.dart';

/// Builds inline spans for the lightweight Markdown dialect used by meows.
///
/// When [showDelimiters] is true the source markers are kept visible (dimmed),
/// which is what the editor uses while typing. The timeline hides them.
List<InlineSpan> buildInlineSpans(
  String text, {
  required TextStyle baseStyle,
  bool showDelimiters = false,
  TextStyle? markerStyle,
  ColorScheme? colorScheme,
  TextStyle? inlineCodeStyle,
  ValueChanged<String>? onLinkTap,
  ValueChanged<String>? onTagTap,
  List<TapGestureRecognizer>? recognizers,
}) {
  final colors = colorScheme ?? ColorSchemes.lightSlate;
  final spans = <InlineSpan>[];
  final buffer = StringBuffer();
  final markers =
      markerStyle ?? baseStyle.copyWith(color: colors.mutedForeground);
  final codeStyle =
      inlineCodeStyle ??
      baseStyle.copyWith(
        fontFamily: 'monospace',
        backgroundColor: colors.muted,
        color: colors.foreground,
        fontSize: (baseStyle.fontSize ?? 16) - 1,
        height: 1.45,
      );
  final linkStyle = baseStyle.copyWith(
    color: colors.foreground,
    decoration: TextDecoration.underline,
    decorationColor: colors.mutedForeground,
    decorationThickness: 1.2,
    fontWeight: FontWeight.w500,
  );

  void flush() {
    if (buffer.isEmpty) {
      return;
    }
    spans.add(TextSpan(text: buffer.toString(), style: baseStyle));
    buffer.clear();
  }

  void addMarker(String value) {
    if (showDelimiters) {
      spans.add(TextSpan(text: value, style: markers));
    }
  }

  void addTapSpan(String display, TextStyle style, VoidCallback? onTap) {
    if (onTap == null) {
      spans.add(TextSpan(text: display, style: style));
      return;
    }
    final recognizer = TapGestureRecognizer()..onTap = onTap;
    recognizers?.add(recognizer);
    spans.add(
      TextSpan(
        text: display,
        style: style,
        recognizer: recognizer,
        mouseCursor: SystemMouseCursors.click,
      ),
    );
  }

  var index = 0;
  while (index < text.length) {
    final remaining = text.substring(index);

    // Inline code
    if (text[index] == '`') {
      final close = text.indexOf('`', index + 1);
      if (close > index + 1) {
        flush();
        addMarker('`');
        spans.add(
          TextSpan(text: text.substring(index + 1, close), style: codeStyle),
        );
        addMarker('`');
        index = close + 1;
        continue;
      }
    }

    // Markdown link [label](url)
    if (text[index] == '[') {
      final match = RegExp(r'^\[([^\]]+)\]\(([^)\s]+)\)').firstMatch(remaining);
      if (match != null) {
        final label = match.group(1)!;
        final url = match.group(2)!;
        flush();
        if (showDelimiters) {
          addMarker('[');
        }
        addTapSpan(
          label,
          linkStyle,
          onLinkTap == null ? null : () => onLinkTap(url),
        );
        if (showDelimiters) {
          addMarker(']($url)');
        }
        index += match.end;
        continue;
      }
    }

    // Bold
    if (remaining.startsWith('**')) {
      final close = text.indexOf('**', index + 2);
      if (close > index + 2) {
        flush();
        addMarker('**');
        spans.add(
          TextSpan(
            text: text.substring(index + 2, close),
            style: baseStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        );
        addMarker('**');
        index = close + 2;
        continue;
      }
    }

    // Strikethrough
    if (remaining.startsWith('~~')) {
      final close = text.indexOf('~~', index + 2);
      if (close > index + 2) {
        flush();
        addMarker('~~');
        spans.add(
          TextSpan(
            text: text.substring(index + 2, close),
            style: baseStyle.copyWith(
              decoration: TextDecoration.lineThrough,
              decorationColor: colors.mutedForeground,
            ),
          ),
        );
        addMarker('~~');
        index = close + 2;
        continue;
      }
    }

    // Italic
    if (text[index] == '*' || text[index] == '_') {
      final marker = text[index];
      final close = text.indexOf(marker, index + 1);
      if (close > index + 1 &&
          text[index + 1] != ' ' &&
          text[close - 1] != ' ') {
        flush();
        addMarker(marker);
        spans.add(
          TextSpan(
            text: text.substring(index + 1, close),
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
        addMarker(marker);
        index = close + 1;
        continue;
      }
    }

    // Bare URLs become links as a small quality-of-life addition.
    if (remaining.startsWith('http://') || remaining.startsWith('https://')) {
      final match = RegExp(r'^https?://[^\s]+').firstMatch(remaining);
      if (match != null) {
        var raw = match.group(0)!;
        var trailing = '';
        while (raw.isNotEmpty &&
            '.,;:!?，。；：！？、）)]】'.contains(raw[raw.length - 1])) {
          trailing = raw[raw.length - 1] + trailing;
          raw = raw.substring(0, raw.length - 1);
        }
        if (raw.isNotEmpty) {
          flush();
          addTapSpan(
            raw,
            linkStyle,
            onLinkTap == null ? null : () => onLinkTap(raw),
          );
          buffer.write(trailing);
          index += match.end;
          continue;
        }
      }
    }

    // Hashtags
    if (text[index] == '#') {
      final previous = index == 0 ? null : text[index - 1];
      if (previous == null || tagBoundaryCharacters.contains(previous)) {
        var end = index + 1;
        while (end < text.length && !tagStopCharacters.contains(text[end])) {
          end++;
        }
        if (end > index + 1) {
          final name = text.substring(index + 1, end);
          flush();
          addTapSpan(
            '#$name',
            baseStyle.copyWith(
              color: colors.foreground,
              fontWeight: FontWeight.w500,
            ),
            onTagTap == null ? null : () => onTagTap(name),
          );
          index = end;
          continue;
        }
      }
    }

    buffer.write(text[index]);
    index++;
  }
  flush();
  return spans;
}

/// A lightweight style bundle used by the editor's text controller.
class InlineMarkdownTheme {
  const InlineMarkdownTheme({
    required this.baseStyle,
    required this.markerStyle,
    required this.colorScheme,
    required this.inlineCodeStyle,
  });

  final TextStyle baseStyle;
  final TextStyle markerStyle;
  final ColorScheme colorScheme;
  final TextStyle inlineCodeStyle;

  factory InlineMarkdownTheme.fromContext(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final base = theme.typography.p.copyWith(
      color: colors.foreground,
      height: 1.62,
    );
    return InlineMarkdownTheme(
      baseStyle: base,
      markerStyle: base.copyWith(
        color: colors.mutedForeground.withValues(alpha: 0.75),
        fontWeight: FontWeight.w400,
        fontStyle: FontStyle.normal,
        decoration: TextDecoration.none,
      ),
      colorScheme: colors,
      inlineCodeStyle: theme.typography.inlineCode.copyWith(
        backgroundColor: colors.muted,
        color: colors.foreground,
        fontSize: (base.fontSize ?? 16) - 1,
        height: 1.45,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
