import 'package:flutter/material.dart';

import '../../models/note.dart';
import '../../state/notes_controller.dart';
import '../../theme/app_theme.dart';
import '../composer/note_composer.dart';

Future<bool?> showEditNoteDialog(
  BuildContext context, {
  required NotesController controller,
  required Note note,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierColor: AppColors.ink.withValues(alpha: 0.32),
    builder: (dialogContext) {
      return _EditNoteDialog(controller: controller, note: note);
    },
  );
}

class _EditNoteDialog extends StatelessWidget {
  const _EditNoteDialog({required this.controller, required this.note});

  final NotesController controller;
  final Note note;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final maxHeight = size.height * 0.86;
    final horizontalInset = size.width < 720 ? 16.0 : 40.0;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: horizontalInset,
        vertical: 26,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 760, maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 14, 14),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.accentWash,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.edit_note_rounded,
                      size: 18,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      '编辑笔记',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  Tooltip(
                    message: '关闭',
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 22),
                child: NoteComposer(
                  controller: controller,
                  initialNote: note,
                  embedded: true,
                  autoFocus: true,
                  submitLabel: '保存',
                  onSubmit: (payload) async {
                    await controller.updateNote(
                      noteId: note.id,
                      content: payload.content,
                      retainedAttachments: payload.retainedAttachments,
                      newImages: payload.newImages,
                    );
                    if (context.mounted) {
                      Navigator.of(context).pop(true);
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
