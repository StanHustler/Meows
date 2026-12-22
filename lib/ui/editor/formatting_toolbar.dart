import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../theme/app_theme.dart';
import 'markdown_formatting.dart';

class MarkdownFormattingToolbar extends StatelessWidget {
  const MarkdownFormattingToolbar({
    super.key,
    required this.controller,
    required this.onAction,
    this.enabled = true,
  });

  final TextEditingController controller;
  final VoidCallback onAction;
  final bool enabled;

  void _run(TextEditingController controller, void Function() action) {
    action();
    onAction();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolButton(
          icon: LucideIcons.bold,
          tooltip: '粗体  Ctrl+B',
          onTap: enabled
              ? () =>
                    _run(controller, () => MarkdownFormatting.bold(controller))
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.italic,
          tooltip: '斜体  Ctrl+I',
          onTap: enabled
              ? () => _run(
                  controller,
                  () => MarkdownFormatting.italic(controller),
                )
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.strikethrough,
          tooltip: '删除线  Ctrl+Shift+X',
          onTap: enabled
              ? () => _run(
                  controller,
                  () => MarkdownFormatting.strikethrough(controller),
                )
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.code,
          tooltip: '行内代码  Ctrl+`',
          onTap: enabled
              ? () => _run(
                  controller,
                  () => MarkdownFormatting.inlineCode(controller),
                )
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.link,
          tooltip: '链接  Ctrl+K',
          onTap: enabled
              ? () =>
                    _run(controller, () => MarkdownFormatting.link(controller))
              : null,
        ),
        const _ToolbarDivider(),
        _ToolButton(
          icon: LucideIcons.list,
          tooltip: '无序列表',
          onTap: enabled
              ? () => _run(
                  controller,
                  () => MarkdownFormatting.bulletList(controller),
                )
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.listOrdered,
          tooltip: '有序列表',
          onTap: enabled
              ? () => _run(
                  controller,
                  () => MarkdownFormatting.numberedList(controller),
                )
              : null,
        ),
        _ToolButton(
          icon: LucideIcons.quote,
          tooltip: '引用',
          onTap: enabled
              ? () =>
                    _run(controller, () => MarkdownFormatting.quote(controller))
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
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return Tooltip(
      tooltip: (context) => TooltipContainer(child: Text(tooltip)),
      child: IconButton.ghost(
        enabled: !disabled,
        onPressed: onTap,
        icon: Icon(icon),
      ),
    );
  }
}
