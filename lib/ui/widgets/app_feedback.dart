import 'package:flutter/material.dart';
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
    showAppSnackBar(context, '这个链接无法打开。');
    return;
  }
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      showAppSnackBar(context, '无法打开链接，请检查系统默认浏览器。');
    }
  } catch (_) {
    if (context.mounted) {
      showAppSnackBar(context, '无法打开链接，请检查系统默认浏览器。');
    }
  }
}

void showAppSnackBar(
  BuildContext context,
  String message, {
  SnackBarAction? action,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) {
    return;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        duration: Duration(seconds: action == null ? 2 : 4),
      ),
    );
}
