import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../models/note.dart';
import '../../state/notes_controller.dart';
import '../composer/note_composer.dart';

Future<bool?> showEditNoteDialog(
  BuildContext context, {
  required NotesController controller,
  required Note note,
}) {
  final completer = showOverlay<bool>(
    context,
    const DialogConfiguration(),
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('编辑笔记'),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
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
                if (dialogContext.mounted) {
                  closeOverlay(dialogContext, true);
                }
              },
            ),
          ),
        ),
        actions: [
          OutlineButton(
            onPressed: () => closeOverlay(dialogContext, false),
            child: const Text('取消'),
          ),
        ],
      );
    },
  );
  return completer.future;
}
