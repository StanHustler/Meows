import 'package:flutter_test/flutter_test.dart';
import 'package:meows/theme/app_theme.dart';

void main() {
  test('app theme uses MiSans as the default sans-serif font', () {
    final theme = buildAppTheme();

    expect(theme.typography.sans.fontFamily, 'MiSans');
    expect(
      theme.typography.sans.fontFamilyFallback,
      contains('Microsoft YaHei UI'),
    );
    expect(theme.typography.inlineCode.fontFamily, contains('GeistMono'));
  });
}
