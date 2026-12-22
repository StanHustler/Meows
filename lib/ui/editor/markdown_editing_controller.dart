import 'package:flutter/widgets.dart';

import '../markdown/inline_markdown.dart';

/// A text controller that paints lightweight Markdown while keeping the raw
/// source editable. Marker characters stay visible but recede visually.
class MarkdownEditingController extends TextEditingController {
  MarkdownEditingController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final theme = InlineMarkdownTheme.fromContext(context);
    final base = style == null
        ? theme.baseStyle
        : theme.baseStyle
              .merge(style)
              .copyWith(
                fontSize: theme.baseStyle.fontSize,
                height: theme.baseStyle.height,
                color: theme.baseStyle.color,
              );
    if (text.isEmpty) {
      return TextSpan(style: base, text: '');
    }
    return TextSpan(
      style: base,
      children: buildInlineSpans(
        text,
        baseStyle: base,
        showDelimiters: true,
        markerStyle: theme.markerStyle,
        colorScheme: theme.colorScheme,
        inlineCodeStyle: theme.inlineCodeStyle,
      ),
    );
  }
}
