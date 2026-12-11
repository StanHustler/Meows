/// The characters that can separate a hashtag from surrounding text.
const String tagBoundaryCharacters =
    ' \t\n\r\u00a0()[]{}<>《》「」『』（）【】'
    ',，.。;；:：!！?？、\'"“”‘’|';

/// Characters that always terminate a tag name.
const String tagStopCharacters =
    ' \t\n\r\u00a0#()[]{}<>《》「」『』（）【】'
    ',，.。;；:：!！?？、\'"“”‘’/\\|';

class TagToken {
  const TagToken({required this.start, required this.end, required this.name});

  /// Index of the leading `#`.
  final int start;

  /// Exclusive index after the tag name.
  final int end;
  final String name;
}

class ActiveTagQuery {
  const ActiveTagQuery({
    required this.start,
    required this.end,
    required this.query,
  });

  final int start;
  final int end;
  final String query;
}

bool _isBoundary(String? previous) =>
    previous == null || tagBoundaryCharacters.contains(previous);

bool _isTagCharacter(String character) =>
    !tagStopCharacters.contains(character);

/// Scans lightweight hashtags, ignoring hashes that appear inside words or URLs.
List<TagToken> scanTags(String text) {
  final result = <TagToken>[];
  var index = 0;
  while (index < text.length) {
    final codeUnit = text.codeUnitAt(index);
    if (codeUnit != 0x23) {
      index++;
      continue;
    }

    final previous = index == 0 ? null : text[index - 1];
    if (!_isBoundary(previous)) {
      index++;
      continue;
    }

    var end = index + 1;
    while (end < text.length && _isTagCharacter(text[end])) {
      end++;
    }

    if (end > index + 1) {
      result.add(
        TagToken(start: index, end: end, name: text.substring(index + 1, end)),
      );
      index = end;
    } else {
      index++;
    }
  }
  return result;
}

/// Returns every hashtag, de-duplicated case-insensitively, in source order.
List<String> extractTagNames(String text) {
  final seen = <String>{};
  final names = <String>[];
  for (final token in scanTags(text)) {
    final key = token.name.toLowerCase();
    if (seen.add(key)) {
      names.add(token.name);
    }
  }
  return names;
}

/// Finds the hashtag currently being typed at [caret].
ActiveTagQuery? findActiveTagQuery(String text, int caret) {
  if (caret < 1 || caret > text.length) {
    return null;
  }

  var start = -1;
  for (var index = caret - 1; index >= 0; index--) {
    final character = text[index];
    if (character == '#') {
      final previous = index == 0 ? null : text[index - 1];
      if (previous == null || tagBoundaryCharacters.contains(previous)) {
        start = index;
      }
      break;
    }
    if (tagStopCharacters.contains(character)) {
      break;
    }
  }
  if (start == -1) {
    return null;
  }

  var end = caret;
  while (end < text.length && !tagStopCharacters.contains(text[end])) {
    end++;
  }
  return ActiveTagQuery(
    start: start,
    end: end,
    query: text.substring(start + 1, caret),
  );
}
