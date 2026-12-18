import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

void main() {
  const encoder = HtmlLabelEncoder();

  test(
    'renders roll media one page per label with escaped RTL and LTR text',
    () async {
      final batch = LabelBatch(
        labels: [
          LabelSpec(
            elements: const [
              LabelText(text: '<منتج & خاص>', role: LabelTextRole.title),
              LabelText(text: 'SKU-42', role: LabelTextRole.code),
              LabelBarcode(
                value: '<invalid>',
                symbology: BarcodeSymbology.ean13,
              ),
            ],
          ),
          LabelSpec(elements: const [LabelText(text: 'Second')]),
        ],
      );
      final payload =
          await encoder.encode(
                batch,
                PrinterProfiles.browser(MediaPresets.rollCard50x30),
              )
              as HtmlPrintPayload;
      final html = payload.html;

      expect(html, contains('@page { size: 50.0mm 30.0mm; margin: 0; }'));
      expect(RegExp(r'<section class="label">').allMatches(html), hasLength(2));
      expect(html, contains('dir="auto"'));
      expect(html, contains('dir="ltr"'));
      expect(html, contains('&lt;منتج &amp; خاص&gt;'));
      expect(html, isNot(contains('<invalid>')));
      expect(html, isNot(contains('<منتج & خاص>')));
    },
  );

  test(
    'renders A4 media as a grid with the configured number of columns',
    () async {
      final payload =
          await encoder.encode(
                LabelBatch(
                  labels: [
                    LabelSpec(elements: const [LabelText(text: 'A')]),
                  ],
                ),
                PrinterProfiles.browser(MediaPresets.a4Sheet),
              )
              as HtmlPrintPayload;

      expect(
        payload.html,
        contains('@page { size: 210.0mm 297.0mm; margin: 5mm; }'),
      );
      expect(payload.html, contains('grid-template-columns: repeat(2,'));
      expect(payload.html, contains('<main class="sheet">'));
    },
  );

  test('supports gap media in browser print mode', () {
    expect(
      encoder.supports(PrinterProfiles.browser(MediaPresets.label70x50)),
      isTrue,
    );
  });

  test('all user text is escaped before insertion into markup', () async {
    const hostile = '"><img src=x onerror=alert(1)>&';
    final payload =
        await encoder.encode(
              LabelBatch(
                labels: [
                  LabelSpec(elements: const [LabelText(text: hostile)]),
                ],
              ),
              PrinterProfiles.browser(MediaPresets.rollCard70x50),
            )
            as HtmlPrintPayload;

    expect(
      payload.html,
      contains('&quot;&gt;&lt;img src=x onerror=alert(1)&gt;&amp;'),
    );
    expect(payload.html, isNot(contains(hostile)));
    expect(payload.html, isNot(contains('<img src=x')));
  });
}
