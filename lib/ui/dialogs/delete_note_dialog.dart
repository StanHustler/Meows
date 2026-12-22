import 'package:shadcn_flutter/shadcn_flutter.dart';

Future<bool> showDeleteNoteDialog(BuildContext context) async {
  final completer = showOverlay<bool>(
    context,
    const DialogConfiguration(),
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('删除这条笔记？'),
        content: const Text('删除后将无法恢复，笔记中的图片附件也会一并移除。'),
        actions: [
          OutlineButton(
            onPressed: () => closeOverlay(dialogContext, false),
            child: const Text('取消'),
          ),
          DestructiveButton(
            onPressed: () => closeOverlay(dialogContext, true),
            child: const Text('删除'),
          ),
        ],
      );
    },
  );
  final result = await completer.future;
  return result ?? false;
}
