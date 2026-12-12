/// A generic printable label; it contains no catalogue-specific concepts.
final class PrintableLabel {
  const PrintableLabel({required this.barcodeSvg, required this.lines});

  final String barcodeSvg;
  final List<String> lines;
}

final class LabelSheetSpec {
  const LabelSheetSpec({
    required this.widthMm,
    required this.heightMm,
    this.marginMm = 1,
    this.barcodeHeightMm = 14,
    this.lineFontSizePt = 7,
  });

  final double widthMm;
  final double heightMm;
  final double marginMm;
  final double barcodeHeightMm;
  final double lineFontSizePt;
}

String buildLabelSheetHtml(
  List<PrintableLabel> labels, {
  required LabelSheetSpec spec,
  String title = 'Labels',
}) {
  final pages = labels.map((label) {
    final lines = label.lines.map((line) =>
      '<div dir="auto">${_escapeHtml(line)}</div>',
    ).join();
    return '<section class="label"><div class="barcode" dir="ltr">'
        '${label.barcodeSvg}</div>$lines</section>';
  }).join();
  return '''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>${_escapeHtml(title)}</title>
<style>
@page { size: ${spec.widthMm}mm ${spec.heightMm}mm; margin: 0; }
* { box-sizing: border-box; }
html, body { margin: 0; padding: 0; }
body { font-family: "IBM Plex Sans Arabic", Tahoma, "Segoe UI", Arial, sans-serif; }
.label { width: ${spec.widthMm}mm; height: ${spec.heightMm}mm; padding: ${spec.marginMm}mm; page-break-after: always; break-after: page; overflow: hidden; text-align: center; }
.label:last-child { page-break-after: auto; break-after: auto; }
.barcode { height: ${spec.barcodeHeightMm}mm; display: flex; justify-content: center; align-items: center; }
.barcode svg { max-width: 100%; max-height: 100%; }
.label div[dir="auto"] { font-size: ${spec.lineFontSizePt}pt; overflow-wrap: anywhere; }
</style>
</head>
<body>$pages</body>
</html>''';
}

String _escapeHtml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
