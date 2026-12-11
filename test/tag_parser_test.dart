import 'package:flutter_test/flutter_test.dart';
import 'package:meows/utils/tag_parser.dart';

void main() {
  group('extractTagNames', () {
    test('finds tags separated by whitespace or punctuation', () {
      expect(extractTagNames('今天 #灵感 和 #Flutter，还有（#windows）'), [
        '灵感',
        'Flutter',
        'windows',
      ]);
    });

    test('does not treat hashes inside words or URLs as tags', () {
      expect(extractTagNames('C# and foo#bar'), isEmpty);
      expect(extractTagNames('https://example.com/page#section'), isEmpty);
    });

    test('de-duplicates tags case-insensitively', () {
      expect(extractTagNames('#Meows #meows #MEOWS #另一个'), ['Meows', '另一个']);
    });

    test('ignores an empty hash', () {
      expect(extractTagNames('这是一个 # 号'), isEmpty);
    });

    test('supports dashes and underscores', () {
      expect(extractTagNames('#flutter-windows #local_first'), [
        'flutter-windows',
        'local_first',
      ]);
    });
  });

  group('findActiveTagQuery', () {
    test('detects a tag being typed at the caret', () {
      final active = findActiveTagQuery('想法 #灵', 5);
      expect(active, isNotNull);
      expect(active!.start, 3);
      expect(active.end, 5);
      expect(active.query, '灵');
    });

    test('opens immediately after the hash', () {
      final active = findActiveTagQuery('想法 #', 4);
      expect(active, isNotNull);
      expect(active!.query, isEmpty);
    });

    test('closes after a trailing space', () {
      expect(findActiveTagQuery('想法 #灵感 ', 7), isNull);
    });

    test('finds the tag when the caret is inside existing text', () {
      final active = findActiveTagQuery('#flutter 笔记', 4);
      expect(active, isNotNull);
      expect(active!.query, 'flu');
      expect(active.end, 8);
    });
  });
}
