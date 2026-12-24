import 'package:flutter_quill/flutter_quill.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:markdown_quill/markdown_quill.dart';

final md.Document _markdownDocument = md.Document(
  encodeHtml: false,
  extensionSet: md.ExtensionSet.gitHubFlavored,
);

/// Parses the note's Markdown dialect into the rich document used by the
/// editor. Soft line breaks are preserved so ordinary multi-line notes don't
/// collapse into a single line.
final MarkdownToDelta _markdownToDelta = MarkdownToDelta(
  markdownDocument: _markdownDocument,
  softLineBreak: true,
);

/// Writes text verbatim. meows stores tags as `#标签` inside note text; those
/// hashes are part of the note content, not Markdown headings, so the default
/// backslash escaping from markdown_quill would corrupt them.
final DeltaToMarkdown _deltaToMarkdown = DeltaToMarkdown(
  customContentHandler: (text, sink) => sink.write(text.value),
);

/// Converts stored Markdown into an editable Quill document.
Document markdownToDocument(String markdown) {
  final normalized = markdown.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  if (normalized.trim().isEmpty) {
    return Document();
  }
  try {
    final delta = _markdownToDelta.convert(normalized);
    if (delta.isEmpty) {
      return Document();
    }
    return Document.fromDelta(delta);
  } catch (_) {
    // Never lose an existing note if its Markdown can't be parsed: fall back
    // to a plain-text document that still round-trips on save.
    return Document.fromJson([
      {'insert': '$normalized\n'},
    ]);
  }
}

/// Serializes the editor document back into the Markdown stored on the note.
String documentToMarkdown(Document document) {
  if (document.toPlainText().trim().isEmpty) {
    return '';
  }
  final markdown = _deltaToMarkdown.convert(document.toDelta());
  return markdown.replaceFirst(RegExp(r'\n+$'), '');
}
