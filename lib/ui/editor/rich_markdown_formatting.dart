import 'package:flutter/widgets.dart' show TextSelection;
import 'package:flutter_quill/flutter_quill.dart';

/// Formatting commands for the rich Markdown editor.
///
/// Toggling follows Quill's attribute model: the document stays plain text
/// plus formatting attributes, and the Markdown source is produced only when
/// the note is saved.
abstract final class RichMarkdownFormatting {
  static bool isActive(QuillController controller, Attribute attribute) {
    final attributes = controller.getSelectionStyle().attributes;
    if (attribute.key == Attribute.list.key) {
      return attributes[Attribute.list.key]?.value == attribute.value;
    }
    return attributes.containsKey(attribute.key);
  }

  static void _toggleInline(QuillController controller, Attribute attribute) {
    final active = isActive(controller, attribute);
    controller.formatSelection(
      active ? Attribute.clone(attribute, null) : attribute,
    );
  }

  static void _toggleBlock(QuillController controller, Attribute attribute) {
    final active = isActive(controller, attribute);
    final attributes = controller.getSelectionStyle().attributes;
    if (active) {
      controller.formatSelection(Attribute.clone(attribute, null));
      return;
    }
    // Block styles are mutually exclusive in the Markdown dialect.
    if (attribute.key == Attribute.list.key &&
        attributes.containsKey(Attribute.blockQuote.key)) {
      controller.formatSelection(Attribute.clone(Attribute.blockQuote, null));
    } else if (attribute.key == Attribute.blockQuote.key &&
        attributes.containsKey(Attribute.list.key)) {
      controller.formatSelection(Attribute.clone(Attribute.list, null));
    }
    controller.formatSelection(attribute);
  }

  static void bold(QuillController controller) =>
      _toggleInline(controller, Attribute.bold);

  static void italic(QuillController controller) =>
      _toggleInline(controller, Attribute.italic);

  static void strikethrough(QuillController controller) =>
      _toggleInline(controller, Attribute.strikeThrough);

  static void inlineCode(QuillController controller) =>
      _toggleInline(controller, Attribute.inlineCode);

  static void bulletList(QuillController controller) =>
      _toggleBlock(controller, Attribute.ul);

  static void numberedList(QuillController controller) =>
      _toggleBlock(controller, Attribute.ol);

  static void quote(QuillController controller) =>
      _toggleBlock(controller, Attribute.blockQuote);

  static void toggleLink(QuillController controller, String? url) {
    controller.formatSelection(Attribute.clone(Attribute.link, url));
  }

  /// Applies [url] to [selection]. A collapsed selection gets a selected
  /// placeholder label that the user can type over.
  static void applyLink(
    QuillController controller, {
    required TextSelection selection,
    required String url,
  }) {
    if (url.isEmpty) {
      controller.updateSelection(selection, ChangeSource.local);
      controller.formatSelection(Attribute.clone(Attribute.link, null));
      return;
    }
    if (selection.isCollapsed) {
      const label = '链接文字';
      controller.replaceText(
        selection.start,
        0,
        label,
        TextSelection(
          baseOffset: selection.start,
          extentOffset: selection.start + label.length,
        ),
      );
      controller.formatSelection(Attribute.clone(Attribute.link, url));
      return;
    }
    controller.updateSelection(selection, ChangeSource.local);
    controller.formatSelection(Attribute.clone(Attribute.link, url));
  }
}
