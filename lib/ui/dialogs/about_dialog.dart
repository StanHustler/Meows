import 'package:shadcn_flutter/shadcn_flutter.dart';

Future<void> showAboutDialog(BuildContext context) async {
  await showOverlay<void>(
    context,
    const DialogConfiguration(),
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('关于 meows'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('一款为快速记录而生的本地笔记应用。'),
              SizedBox(height: 12),
              Text('版本 1.0.0'),
              SizedBox(height: 4),
              Text('Flutter · shadcn_flutter'),
              SizedBox(height: 12),
              Text('笔记和图片都保存在本机，不会上传。'),
            ],
          ),
        ),
        actions: [
          PrimaryButton(
            onPressed: () => closeOverlay(dialogContext),
            child: const Text('好的'),
          ),
        ],
      );
    },
  ).future;
}
