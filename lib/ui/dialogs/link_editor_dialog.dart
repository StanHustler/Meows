import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Asks for the address to attach to the current editor selection.
///
/// Returns the trimmed URL, or `null` when the dialog was cancelled.
Future<String?> showLinkEditorDialog(
  BuildContext context, {
  String? initialUrl,
  bool hasSelection = false,
}) async {
  final completer = showOverlay<String>(
    context,
    const DialogConfiguration(),
    builder: (dialogContext) => _LinkEditorDialog(
      initialUrl: initialUrl ?? '',
      hasSelection: hasSelection,
    ),
  );
  return completer.future;
}

class _LinkEditorDialog extends StatefulWidget {
  const _LinkEditorDialog({
    required this.initialUrl,
    required this.hasSelection,
  });

  final String initialUrl;
  final bool hasSelection;

  @override
  State<_LinkEditorDialog> createState() => _LinkEditorDialogState();
}

class _LinkEditorDialogState extends State<_LinkEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final text = widget.initialUrl;
    _controller = TextEditingController(text: text)
      ..selection = TextSelection(baseOffset: 0, extentOffset: text.length);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirm() {
    final url = _controller.text.trim();
    if (url.isEmpty) {
      return;
    }
    closeOverlay(context, url);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.hasSelection ? '编辑链接' : '插入链接'),
      content: SizedBox(
        width: 380,
        child: TextField(
          controller: _controller,
          autofocus: true,
          hintText: 'https://example.com',
          onSubmitted: (_) => _confirm(),
        ),
      ),
      actions: [
        OutlineButton(
          onPressed: () => closeOverlay(context, null),
          child: const Text('取消'),
        ),
        PrimaryButton(onPressed: _confirm, child: const Text('确定')),
      ],
    );
  }
}
