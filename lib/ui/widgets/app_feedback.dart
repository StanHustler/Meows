import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openExternalLink(BuildContext context, String rawUrl) async {
  var value = rawUrl.trim();
  if (value.isEmpty) {
    return;
  }
  if (!value.contains('://') && !value.startsWith('mailto:')) {
    value = 'https://$value';
  }
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !(uri.scheme == 'http' ||
          uri.scheme == 'https' ||
          uri.scheme == 'mailto')) {
    showAppSnackBar(context, '这个链接无法打开。', error: true);
    return;
  }
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      showAppSnackBar(context, '无法打开链接，请检查系统默认浏览器。', error: true);
    }
  } catch (_) {
    if (context.mounted) {
      showAppSnackBar(context, '无法打开链接，请检查系统默认浏览器。', error: true);
    }
  }
}

/// Shows a default-styled shadcn_flutter toast at the bottom of the window.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool error = false,
}) {
  final colors = Theme.of(context).colorScheme;
  showToast(
    context: context,
    location: ToastLocation.bottomCenter,
    showDuration: Duration(seconds: error ? 3 : 2),
    builder: (context, overlay) {
      return SurfaceCard(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                error ? LucideIcons.circleAlert : LucideIcons.circleCheck,
                size: 16,
                color: error
                    ? Theme.of(context).colorScheme.destructive
                    : colors.mutedForeground,
              ),
              const SizedBox(width: 8),
              Flexible(child: Text(message).small()),
            ],
          ),
        ),
      );
    },
  );
}
