import 'package:barcode/barcode.dart';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'barcode_label.dart';
import 'barcode_label_limits.dart';

final class BarcodeLabelDocument implements PrintableDocument {
  const BarcodeLabelDocument({
    required this.labels,
    this.productName,
  });

  final List<BarcodeLabel> labels;
  final String? productName;

  @override
  String get title => 'Barcode labels';

  @override
  PaperSpec get paper => const PaperSpec.custom(
    widthMm: BarcodeLabelLimits.defaultWidthMm,
    heightMm: BarcodeLabelLimits.defaultHeightMm,
  );

  @override
  List<PrintFormat> get supportedFormats => const [PrintFormat.html];

  @override
  PrintPayload render(PrintFormat format) {
    if (format != PrintFormat.html) {
      throw UnsupportedError('Barcode labels only render as HTML.');
    }
    final printable = <PrintableLabel>[];
    for (final label in labels) {
      final barcode = _barcodeFor(label.barcodeType);
      if (barcode == null || !barcode.isValid(label.barcode)) continue;
      try {
        final svg = barcode.toSvg(
          label.barcode,
          width: 360,
          height: 110,
          drawText: false,
          fullSvg: true,
        );
        final lines = <String>[
          if ((label.productName ?? productName)?.trim().isNotEmpty ?? false)
            (label.productName ?? productName)!.trim(),
          if (label.sku.trim().isNotEmpty) label.sku.trim(),
          if ([label.colorName, label.sizeName]
              .where((value) => value?.trim().isNotEmpty ?? false)
              .isNotEmpty)
            [
              label.colorName?.trim(),
              label.sizeName?.trim(),
            ].where((value) => value?.isNotEmpty ?? false).join(' / '),
        ];
        printable.add(PrintableLabel(barcodeSvg: svg, lines: lines));
      } catch (_) {
        // Invalid or unrenderable barcodes are excluded from this print batch.
      }
    }
    return HtmlPrintPayload(
      buildLabelSheetHtml(
        printable,
        spec: const LabelSheetSpec(
          widthMm: BarcodeLabelLimits.defaultWidthMm,
          heightMm: BarcodeLabelLimits.defaultHeightMm,
        ),
        title: title,
      ),
    );
  }

  Barcode? _barcodeFor(String type) => switch (type.toUpperCase()) {
    'EAN13' => Barcode.ean13(),
    'EAN8' => Barcode.ean8(),
    'UPC' || 'UPCA' => Barcode.upcA(),
    'UPCE' => Barcode.upcE(),
    'CODE128' => Barcode.code128(),
    'CODE39' => Barcode.code39(),
    'ITF14' => Barcode.itf14(),
    _ => null,
  };
}
