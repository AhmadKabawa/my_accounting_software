import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/html_copies.dart';

void main() {
  test('keeps one copy unchanged', () {
    const html = '<html><body><p>A</p></body></html>';
    expect(repeatHtmlBody(html, 1), html);
  });

  test('repeats body content without duplicating wrappers', () {
    expect(
      repeatHtmlBody('<html><body>A</body></html>', 3),
      '<html><body>AAA</body></html>',
    );
  });

  test('returns unchanged HTML when body tags are absent', () {
    const html = '<main>content</main>';
    expect(repeatHtmlBody(html, 2), html);
  });

  test('matches uppercase body tags', () {
    expect(
      repeatHtmlBody('<HTML><BODY>A</BODY></HTML>', 2),
      '<HTML><BODY>AA</BODY></HTML>',
    );
  });

  test('supports a large copy count', () {
    final result = repeatHtmlBody('<body>A</body>', 1000);
    expect(result, '<body>${List<String>.filled(1000, 'A').join()}</body>');
  });
}
