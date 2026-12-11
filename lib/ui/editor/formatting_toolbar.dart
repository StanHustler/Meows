import 'package:flutter/material.dart';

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
          icon: Icons.format_bold_rounded,
          tooltip: '粗体  Ctrl+B',
          onTap: enabled
              ? () =>
                    _run(controller, () => MarkdownFormatting.bold(controller))
              : null,
        ),
        _ToolButton(
          icon: Icons.format_italic_rounded,
          tooltip: '斜体  Ctrl+I',
          onTap: enabled
              ? () => _run(
                  controller,
                  () => MarkdownFormatting.italic(controller),
                )
              : null,
        ),
        _ToolButton(
          icon: Icons.format_strikethrough_rounded,
          tooltip: '删除线  Ctrl+Shift+X',
          onTap: enabled
              ? () => _run(
                  controller,
                  () => MarkdownFormatting.strikethrough(controller),
                )
              : null,
        ),
        _ToolButton(
          icon: Icons.code_rounded,
          tooltip: '行内代码  Ctrl+`',
          onTap: enabled
              ? () => _run(
                  controller,
                  () => MarkdownFormatting.inlineCode(controller),
                )
              : null,
        ),
        _ToolButton(
          icon: Icons.link_rounded,
          tooltip: '链接  Ctrl+K',
          onTap: enabled
              ? () =>
                    _run(controller, () => MarkdownFormatting.link(controller))
              : null,
        ),
        const _ToolbarDivider(),
        _ToolButton(
          icon: Icons.format_list_bulleted_rounded,
          tooltip: '无序列表',
          onTap: enabled
              ? () => _run(
                  controller,
                  () => MarkdownFormatting.bulletList(controller),
                )
              : null,
        ),
        _ToolButton(
          icon: Icons.format_list_numbered_rounded,
          tooltip: '有序列表',
          onTap: enabled
              ? () => _run(
                  controller,
                  () => MarkdownFormatting.numberedList(controller),
                )
              : null,
        ),
        _ToolButton(
          icon: Icons.format_quote_rounded,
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
      color: AppColors.border,
    );
  }
}

class _ToolButton extends StatefulWidget {
  const _ToolButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  State<_ToolButton> createState() => _ToolButtonState();
}

class _ToolButtonState extends State<_ToolButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onTap == null;
    return Semantics(
      button: true,
      enabled: !disabled,
      label: widget.tooltip,
      child: Tooltip(
        excludeFromSemantics: true,
        message: widget.tooltip,
        child: MouseRegion(
          cursor: disabled
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 29,
              height: 29,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: _hovered && !disabled
                    ? AppColors.ink.withValues(alpha: 0.055)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(
                widget.icon,
                size: 18,
                color: disabled
                    ? AppColors.inkFaint.withValues(alpha: 0.5)
                    : _hovered
                    ? AppColors.ink
                    : AppColors.inkSoft,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
