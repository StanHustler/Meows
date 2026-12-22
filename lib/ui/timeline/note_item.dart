import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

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
      showAppSnackBar(context, '这条笔记没有正文可复制。', error: true);
      return;
    }
    await Clipboard.setData(ClipboardData(text: body));
    if (mounted) {
      showAppSnackBar(context, '已复制正文');
    }
  }

  void _openActions(BuildContext anchorContext) {
    showDropdown<void>(
      context: anchorContext,
      builder: (menuContext) {
        final destructive = Theme.of(menuContext).colorScheme.destructive;
        return DropdownMenu(
          children: [
            MenuButton(
              leading: const Icon(LucideIcons.pencil),
              onPressed: (_) {
                Future<void>.microtask(() {
                  if (mounted) {
                    widget.onEdit();
                  }
                });
              },
              child: const Text('编辑'),
            ),
            MenuButton(
              leading: const Icon(LucideIcons.copy),
              onPressed: (_) => _copyBody(),
              child: const Text('复制正文'),
            ),
            const MenuDivider(),
            MenuButton(
              leading: Icon(LucideIcons.trash2, color: destructive),
              onPressed: (_) {
                Future<void>.microtask(() {
                  if (mounted) {
                    widget.onDelete();
                  }
                });
              },
              child: Text('删除', style: TextStyle(color: destructive)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final noteTags = note.tagIds
        .map(widget.controller.tagById)
        .whereType<NoteTag>()
        .toList(growable: false);
    final images = note.attachments;

    return Card(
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
              const SizedBox(width: 8),
              Builder(
                builder: (anchorContext) {
                  return Tooltip(
                    tooltip: (context) =>
                        const TooltipContainer(child: Text('更多操作')),
                    child: IconButton.ghost(
                      onPressed: () => _openActions(anchorContext),
                      size: ButtonSize.small,
                      icon: const Icon(LucideIcons.ellipsis),
                    ),
                  );
                },
              ),
            ],
          ),
          if (images.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildImages(context, images),
          ],
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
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
              Text(formatNoteTime(note.createdAt)).xSmall().muted(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImages(BuildContext context, List<NoteAttachment> images) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final thumbSize = constraints.maxWidth < 540 ? 102.0 : 122.0;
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

class _NoteTagChip extends StatelessWidget {
  const _NoteTagChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Clickable(
      onPressed: onTap,
      child: SecondaryBadge(child: Text('#$label')),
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
    final colors = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: '预览图片 ${widget.fileName}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            width: widget.size,
            height: widget.size,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colors.muted,
              borderRadius: context.radiusMd,
              border: Border.all(color: colors.border),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.file(
                  File(widget.path),
                  fit: BoxFit.cover,
                  cacheWidth: (widget.size * 2.2).round(),
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Icon(
                        LucideIcons.imageOff,
                        size: 21,
                        color: colors.mutedForeground,
                      ),
                    );
                  },
                ),
                IgnorePointer(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 120),
                    opacity: _hovered ? 1 : 0,
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: 0.18),
                      child: Center(
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            LucideIcons.maximize2,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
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
