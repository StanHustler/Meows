import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/note.dart';
import '../../models/note_attachment.dart';
import '../../models/note_tag.dart';
import '../../state/notes_controller.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_format.dart';
import '../dialogs/image_preview_dialog.dart';
import '../markdown/markdown_view.dart';
import '../widgets/app_feedback.dart';

class NoteItem extends StatefulWidget {
  const NoteItem({
    super.key,
    required this.note,
    required this.controller,
    required this.onEdit,
    required this.onDelete,
    required this.onTagNameTap,
    required this.onTagTap,
  });

  final Note note;
  final NotesController controller;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<String> onTagNameTap;
  final ValueChanged<String> onTagTap;

  @override
  State<NoteItem> createState() => _NoteItemState();
}

class _NoteItemState extends State<NoteItem> {
  Note get note => widget.note;

  Future<void> _copyBody() async {
    final body = note.content.trim();
    if (body.isEmpty) {
      showAppSnackBar(context, '这条笔记没有正文可复制。');
      return;
    }
    await Clipboard.setData(ClipboardData(text: body));
    if (mounted) {
      showAppSnackBar(context, '已复制正文');
    }
  }

  void _onAction(_NoteAction action) {
    switch (action) {
      case _NoteAction.edit:
        widget.onEdit();
      case _NoteAction.copy:
        _copyBody();
      case _NoteAction.delete:
        widget.onDelete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final noteTags = note.tagIds
        .map(widget.controller.tagById)
        .whereType<NoteTag>()
        .toList(growable: false);
    final images = note.attachments;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 14, 6, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: MarkdownView(
                  text: note.content,
                  onLinkTap: (url) => openExternalLink(context, url),
                  onTagTap: widget.onTagNameTap,
                ),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<_NoteAction>(
                tooltip: '更多操作',
                position: PopupMenuPosition.under,
                padding: EdgeInsets.zero,
                splashRadius: 16,
                iconSize: 19,
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: AppColors.inkFaint,
                ),
                onSelected: _onAction,
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: _NoteAction.edit,
                    height: 38,
                    child: _MenuLabel(icon: Icons.edit_outlined, label: '编辑'),
                  ),
                  const PopupMenuItem(
                    value: _NoteAction.copy,
                    height: 38,
                    child: _MenuLabel(
                      icon: Icons.content_copy_rounded,
                      label: '复制正文',
                    ),
                  ),
                  const PopupMenuDivider(height: 7),
                  const PopupMenuItem(
                    value: _NoteAction.delete,
                    height: 38,
                    child: _MenuLabel(
                      icon: Icons.delete_outline_rounded,
                      label: '删除',
                      danger: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (images.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildImages(context, images),
          ],
          const SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: noteTags.isEmpty
                    ? const SizedBox.shrink()
                    : Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final tag in noteTags)
                            _NoteTagChip(
                              label: tag.name,
                              onTap: () => widget.onTagTap(tag.id),
                            ),
                        ],
                      ),
              ),
              if (noteTags.isNotEmpty) const SizedBox(width: 12),
              Tooltip(
                message: formatFullTime(note.createdAt),
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    formatNoteTime(note.createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: AppColors.inkFaint,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImages(BuildContext context, List<NoteAttachment> images) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final thumbSize = constraints.maxWidth < 540 ? 102.0 : 126.0;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final attachment in images)
              _NoteImage(
                path: widget.controller.attachmentPath(attachment),
                fileName: attachment.fileName,
                size: thumbSize,
                onTap: () => showImagePreview(
                  context,
                  path: widget.controller.attachmentPath(attachment),
                  fileName: attachment.fileName,
                ),
              ),
          ],
        );
      },
    );
  }
}

enum _NoteAction { edit, copy, delete }

class _MenuLabel extends StatelessWidget {
  const _MenuLabel({
    required this.icon,
    required this.label,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.inkSoft;
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 9),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: danger ? AppColors.danger : AppColors.ink,
          ),
        ),
      ],
    );
  }
}

class _NoteTagChip extends StatefulWidget {
  const _NoteTagChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_NoteTagChip> createState() => _NoteTagChipState();
}

class _NoteTagChipState extends State<_NoteTagChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '筛选标签 #${widget.label}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
            decoration: BoxDecoration(
              color: _hovered ? AppColors.accentSoft : AppColors.accentWash,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: _hovered ? 0.2 : 0.1),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '#',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: FontWeight.w500,
                    color: AppColors.accent,
                  ),
                ),
                Text(
                  widget.label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.2,
                    fontWeight: FontWeight.w500,
                    color: AppColors.accentStrong,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteImage extends StatefulWidget {
  const _NoteImage({
    required this.path,
    required this.fileName,
    required this.size,
    required this.onTap,
  });

  final String path;
  final String fileName;
  final double size;
  final VoidCallback onTap;

  @override
  State<_NoteImage> createState() => _NoteImageState();
}

class _NoteImageState extends State<_NoteImage> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '预览图片 ${widget.fileName}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Tooltip(
          message: widget.fileName,
          child: GestureDetector(
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: widget.size,
              height: widget.size,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: _hovered ? AppColors.borderStrong : AppColors.border,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(widget.path),
                    fit: BoxFit.cover,
                    cacheWidth: (widget.size * 2.2).round(),
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 22,
                          color: AppColors.inkFaint,
                        ),
                      );
                    },
                  ),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 120),
                    opacity: _hovered ? 1 : 0,
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.12),
                      alignment: Alignment.center,
                      child: Container(
                        width: 29,
                        height: 29,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.open_in_full_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
