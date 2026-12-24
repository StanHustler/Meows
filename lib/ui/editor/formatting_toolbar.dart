import 'package:flutter_quill/flutter_quill.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../theme/app_theme.dart';
import 'rich_markdown_formatting.dart';

/// Formatting controls for the WYSIWYG composer.
///
/// The toolbar talks to the Quill document directly, so formatting applied
/// here is reflected both in the editor and in the saved Markdown.
class MarkdownFormattingToolbar extends StatelessWidget {
  const MarkdownFormattingToolbar({
    super.key,
    required this.controller,
    required this.onAction,
    required this.onLink,
    this.enabled = true,
  });

  final QuillController controller;
  final VoidCallback onAction;
  final VoidCallback onLink;
  final bool enabled;

  void _run(void Function() action) {
    action();
    onAction();
  }

  bool _active(Attribute attribute) =>
      RichMarkdownFormatting.isActive(controller, attribute);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolButton(
          icon: LucideIcons.bold,
          tooltip: '粗体  Ctrl+B',
          active: _active(Attribute.bold),
          onTap: enabled
              ? () => _run(() => RichMarkdownFormatting.bold(controller))
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.italic,
          tooltip: '斜体  Ctrl+I',
          active: _active(Attribute.italic),
          onTap: enabled
              ? () => _run(() => RichMarkdownFormatting.italic(controller))
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.strikethrough,
          tooltip: '删除线  Ctrl+Shift+X',
          active: _active(Attribute.strikeThrough),
          onTap: enabled
              ? () =>
                    _run(() => RichMarkdownFormatting.strikethrough(controller))
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.code,
          tooltip: '行内代码  Ctrl+`',
          active: _active(Attribute.inlineCode),
          onTap: enabled
              ? () => _run(() => RichMarkdownFormatting.inlineCode(controller))
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.link,
          tooltip: '链接  Ctrl+K',
          active: _active(Attribute.link),
          onTap: enabled ? onLink : null,
        ),
        const _ToolbarDivider(),
        _ToolButton(
          icon: LucideIcons.list,
          tooltip: '无序列表',
          active: _active(Attribute.ul),
          onTap: enabled
              ? () => _run(() => RichMarkdownFormatting.bulletList(controller))
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.listOrdered,
          tooltip: '有序列表',
          active: _active(Attribute.ol),
          onTap: enabled
              ? () =>
                    _run(() => RichMarkdownFormatting.numberedList(controller))
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.quote,
          tooltip: '引用',
          active: _active(Attribute.blockQuote),
          onTap: enabled
              ? () => _run(() => RichMarkdownFormatting.quote(controller))
              : null,
        ),
      ],
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 18,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      color: context.colors.border,
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final button = IconButton.ghost(
      enabled: !disabled,
      onPressed: onTap,
      icon: Icon(icon),
    );
    return Tooltip(
      tooltip: (context) => TooltipContainer(child: Text(tooltip)),
      child: active
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: context.colors.secondary,
                borderRadius: context.radiusSm,
              ),
              child: button,
            )
          : button,
    );
  }
}
