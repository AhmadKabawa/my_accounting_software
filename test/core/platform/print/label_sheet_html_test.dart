import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

void main() {
  test('escapes all HTML-sensitive label text and title characters', () {
    final html = buildLabelSheetHtml(
      const [
        PrintableLabel(
          barcodeSvg: '<svg></svg>',
          lines: ['<script>alert("x") & \'y\'</script>'],
          caption: '<script>&',
        ),
      ],
      spec: const LabelSheetSpec(widthMm: 50, heightMm: 30),
      title: 'A & B',
    );

    expect(html, contains('A &amp; B'));
    expect(html, contains('class="caption" dir="ltr">&lt;script&gt;&amp;</div>'));
    expect(
      html,
      contains('&lt;script&gt;alert(&quot;x&quot;) &amp; &#39;y&#39;&lt;/script&gt;'),
    );
    expect(html, isNot(contains('<script>')));
  });

  test('omits a null caption', () {
    final html = buildLabelSheetHtml(
      const [
        PrintableLabel(barcodeSvg: '<svg></svg>', lines: ['SKU']),
      ],
      spec: const LabelSheetSpec(widthMm: 50, heightMm: 30),
    );

    expect(html, isNot(contains('class="caption"')));
  });

  test('creates one physical page per label with automatic text direction', () {
    final html = buildLabelSheetHtml(
      const [
        PrintableLabel(barcodeSvg: '<svg></svg>', lines: ['منتج']),
        PrintableLabel(barcodeSvg: '<svg></svg>', lines: ['Product']),
      ],
      spec: const LabelSheetSpec(widthMm: 50, heightMm: 30),
    );

    expect(RegExp(r'<section class="label">').allMatches(html), hasLength(2));
    expect(html, contains('@page { size: 50.0mm 30.0mm; margin: 0; }'));
    expect(html, contains('dir="auto"'));
    expect(html, contains('dir="ltr"'));
    expect(html, contains('IBM Plex Sans Arabic'));
  });
}
