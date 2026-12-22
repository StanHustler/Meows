import 'dart:io';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../theme/app_theme.dart';

Future<void> showImagePreview(
  BuildContext context, {
  required String path,
  String? fileName,
}) {
  final title = fileName?.trim().isNotEmpty == true ? fileName!.trim() : '图片预览';
  final completer = showOverlay<void>(
    context,
    const DialogConfiguration(),
    builder: (dialogContext) {
      final colors = Theme.of(dialogContext).colorScheme;
      final size = MediaQuery.sizeOf(dialogContext);
      return AlertDialog(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 720,
            maxHeight: (size.height - 220).clamp(180, 620),
          ),
          child: ClipRRect(
            borderRadius: context.radiusMd,
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 5,
              child: Image.file(
                File(path),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 360,
                    height: 240,
                    color: colors.muted,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.imageOff,
                          size: 28,
                          color: colors.mutedForeground,
                        ),
                        const SizedBox(height: 8),
                        const Text('图片无法加载').small().muted(),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        actions: [
          OutlineButton(
            onPressed: () => closeOverlay(dialogContext),
            child: const Text('关闭'),
          ),
        ],
      );
    },
  );
  return completer.future;
}
