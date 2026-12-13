/// A generic printable label; it contains no catalogue-specific concepts.
final class PrintableLabel {
  const PrintableLabel({
    required this.barcodeSvg,
    required this.lines,
    this.ltrLineIndexes = const {},
    this.caption,
  });

  final String barcodeSvg;
  final List<String> lines;

  /// Optional direction overrides for codes embedded among natural-language
  /// lines (for example an SKU). All other text uses automatic direction.
  final Set<int> ltrLineIndexes;
  final String? caption;
}

final class LabelSheetSpec {
  const LabelSheetSpec({
    required this.widthMm,
    required this.heightMm,
    this.marginMm = 1,
    // Assumed budget: barcode 12 + caption 7pt (2.96) + three lines
    // (8+7+7pt = 9.31) + 2mm margins = 26.27mm within 30mm.
    // This is a layout estimate; verify on the target printer.
    this.barcodeHeightMm = 12,
    this.captionFontSizePt = 7,
    this.primaryLineFontSizePt = 8,
    this.secondaryLineFontSizePt = 7,
  });

  final double widthMm;
  final double heightMm;
  final double marginMm;
  final double barcodeHeightMm;
  final double captionFontSizePt;
  final double primaryLineFontSizePt;
  final double secondaryLineFontSizePt;
}

String buildLabelSheetHtml(
  List<PrintableLabel> labels, {
  required LabelSheetSpec spec,
  String title = 'Labels',
}) {
  final pages = labels.map((label) {
    final lines = label.lines.indexed.map((entry) {
      final index = entry.$1;
      final line = entry.$2;
      final direction = label.ltrLineIndexes.contains(index) ? 'ltr' : 'auto';
      final role = index == 0 ? 'primary-line' : 'secondary-line';
      return '<div class="$role" dir="$direction">${_escapeHtml(line)}</div>';
    }).join();
    final caption = label.caption == null
        ? ''
        : '<div class="caption" dir="ltr">'
            '${_escapeHtml(label.caption!)}</div>';
    return '<section class="label"><div class="barcode" dir="ltr">'
        '${label.barcodeSvg}</div>$caption$lines</section>';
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
.caption { font-size: ${spec.captionFontSizePt}pt; direction: ltr; }
.primary-line { font-size: ${spec.primaryLineFontSizePt}pt; overflow-wrap: anywhere; }
.secondary-line { font-size: ${spec.secondaryLineFontSizePt}pt; overflow-wrap: anywhere; }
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
