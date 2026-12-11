import 'dart:io';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

Future<void> showImagePreview(
  BuildContext context, {
  required String path,
  String? fileName,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.84),
    barrierDismissible: true,
    builder: (dialogContext) {
      final size = MediaQuery.sizeOf(dialogContext);
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(
          horizontal: size.width < 700 ? 20 : 64,
          vertical: size.height < 600 ? 28 : 56,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: size.width - (size.width < 700 ? 40 : 128),
                  maxHeight: size.height - (size.height < 600 ? 56 : 112),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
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
                          color: AppColors.surfaceMuted,
                          alignment: Alignment.center,
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.broken_image_outlined,
                                size: 30,
                                color: AppColors.inkFaint,
                              ),
                              SizedBox(height: 8),
                              Text(
                                '图片无法加载',
                                style: TextStyle(
                                  color: AppColors.inkSoft,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: -8,
              right: -8,
              child: Tooltip(
                message: '关闭',
                child: IconButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withValues(alpha: 0.55),
                    foregroundColor: Colors.white,
                    hoverColor: Colors.white.withValues(alpha: 0.12),
                    minimumSize: const Size(38, 38),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ),
            ),
            if (fileName != null && fileName.trim().isNotEmpty)
              Positioned(
                bottom: -34,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.48),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
