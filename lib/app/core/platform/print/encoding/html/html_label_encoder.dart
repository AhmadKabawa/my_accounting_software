import '../../device/media_spec.dart';
import '../../device/printer_profile.dart';
import '../../label/label_batch.dart';
import '../../label/label_element.dart';
import '../../print_payload.dart';
import '../label_encoder.dart';
import 'html_escape.dart';

/// Encodes shared label content into a browser-printable HTML document.
final class HtmlLabelEncoder implements LabelEncoder {
  const HtmlLabelEncoder();

  @override
  PrinterLanguage get language => PrinterLanguage.html;

  @override
  bool supports(PrinterProfile profile) =>
      profile.language == language &&
      profile.transport == PrinterTransportKind.browser;

  @override
  Future<PrintPayload> encode(LabelBatch batch, PrinterProfile profile) async {
    final media = profile.media;
    final sheet = media.kind == MediaKind.sheet;
    final labels = batch.expanded.map((label) {
      final elements = label.elements.map(_renderElement).join();
      return '<section class="label">$elements</section>';
    }).join();
    final pageSize = sheet
        ? '${media.widthMm}mm ${media.heightMm}mm'
        : '${media.widthMm}mm ${media.heightMm}mm';
    final css = _styles(media, sheet);
    return HtmlPrintPayload('''<!doctype html>
<html lang="ar">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
@page { size: $pageSize; margin: ${sheet ? '5mm' : '0'}; }
* { box-sizing: border-box; }
html, body { margin: 0; padding: 0; }
body { font-family: "IBM Plex Sans Arabic", Tahoma, "Segoe UI", Arial, sans-serif; }
$css
</style>
</head>
<body>
${sheet ? '<main class="sheet">$labels</main>' : labels}
</body>
</html>''');
  }

  String _renderElement(LabelElement element) {
    if (element is LabelText) {
      final direction = element.role == LabelTextRole.code
          ? 'ltr'
          : switch (element.direction) {
              LabelTextDirection.auto => 'auto',
              LabelTextDirection.ltr => 'ltr',
              LabelTextDirection.rtl => 'rtl',
            };
      final role = element.role.name;
      final weight = element.bold ? 'bold' : 'normal';
      return '<div class="text $role" dir="$direction" style="font-weight:$weight">'
          '${escapePrintHtml(element.text)}</div>';
    }
    if (element is LabelBarcode) {
      final svg = element.symbology.toSvg(
        element.value,
        width: 360,
        height: 110,
      );
      if (svg == null) return '';
      final value = element.showValue
          ? '<div class="barcode-value" dir="ltr">${escapePrintHtml(element.value)}</div>'
          : '';
      return '<div class="barcode" dir="ltr">$svg</div>$value';
    }
    return '';
  }

  String _styles(MediaSpec media, bool sheet) {
    final compact = media.widthMm <= 50 && media.heightMm <= 30;
    final title = compact ? 8 : 13;
    final subtitle = compact ? 6 : 9;
    final body = compact ? 7 : 10;
    final code = compact ? 7 : 9;
    final price = compact ? 10 : 15;
    final note = compact ? 5 : 8;
    if (sheet) {
      return '''
.sheet { display: grid; grid-template-columns: repeat(${media.columns}, minmax(0, 1fr)); gap: 2mm; }
.label { min-height: 35mm; padding: 3mm; border: 0.2mm solid #bbb; break-inside: avoid; text-align: center; }
''' +
          _textStyles(title, subtitle, body, code, price, note);
    }
    return '''
.label { width: ${media.widthMm}mm; height: ${media.heightMm}mm; padding: 1mm; overflow: hidden; display: flex; flex-direction: column; align-items: center; justify-content: center; text-align: center; page-break-after: always; break-after: page; }
.label:last-child { page-break-after: auto; break-after: auto; }
.barcode { width: 100%; max-height: ${compact ? 12 : 22}mm; display: flex; justify-content: center; overflow: hidden; }
.barcode svg { max-width: 100%; max-height: 100%; }
.barcode-value { font-family: IBMPlexMono, monospace; font-size: ${compact ? 5 : 7}pt; line-height: 1.1; }
''' +
        _textStyles(title, subtitle, body, code, price, note);
  }

  String _textStyles(
    int title,
    int subtitle,
    int body,
    int code,
    int price,
    int note,
  ) =>
      '''
.text { width: 100%; overflow-wrap: anywhere; line-height: 1.15; }
.title { font-size: ${title}pt; font-weight: 700; }
.subtitle { font-size: ${subtitle}pt; }
.body { font-size: ${body}pt; }
.code { font-family: IBMPlexMono, monospace; font-size: ${code}pt; direction: ltr; }
.price { font-size: ${price}pt; font-weight: 700; }
.note { font-size: ${note}pt; }
''';
}
