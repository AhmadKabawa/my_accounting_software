import 'package:barcode/barcode.dart';

import 'package:accounting_software/app/core/platform/print/print.dart';
import 'barcode_label.dart';
import 'barcode_label_limits.dart';

final class _RenderedBarcodeLabels {
  const _RenderedBarcodeLabels(this.printable, this.skipped);

  final List<PrintableLabel> printable;
  final List<BarcodeLabel> skipped;
}

final class BarcodeLabelDocument implements PrintableDocument {
  const BarcodeLabelDocument({
    required this.labels,
    this.productName,
    this.copiesPerLabel = 1,
  });

  final List<BarcodeLabel> labels;
  final String? productName;
  final int copiesPerLabel;

  late final _RenderedBarcodeLabels _renderedLabels =
      _buildRenderedLabels();

  @override
  String get title => 'Barcode labels';

  @override
  PaperSpec get paper => const PaperSpec.custom(
    widthMm: BarcodeLabelLimits.defaultWidthMm,
    heightMm: BarcodeLabelLimits.defaultHeightMm,
    marginMm: 1,
  );

  @override
  List<PrintFormat> get supportedFormats => const [PrintFormat.html];

  List<BarcodeLabel> get skippedLabels => _renderedLabels.skipped;

  List<PrintableLabel> get printableLabels => _renderedLabels.printable;

  _RenderedBarcodeLabels _buildRenderedLabels() {
    final printable = <PrintableLabel>[];
    final skipped = <BarcodeLabel>[];
    for (final label in labels) {
      final rendered = _renderLabel(label);
      if (rendered == null) {
        skipped.add(label);
      } else {
        for (var copy = 0; copy < copiesPerLabel; copy++) {
          printable.add(rendered);
        }
      }
    }
    return _RenderedBarcodeLabels(
      List.unmodifiable(printable),
      List.unmodifiable(skipped),
    );
  }

  @override
  PrintPayload render(PrintFormat format) {
    if (format != PrintFormat.html) {
      throw UnsupportedError('Barcode labels only render as HTML.');
    }
    return HtmlPrintPayload(
      buildLabelSheetHtml(
        printableLabels,
        spec: const LabelSheetSpec(
          widthMm: BarcodeLabelLimits.defaultWidthMm,
          heightMm: BarcodeLabelLimits.defaultHeightMm,
        ),
        title: title,
      ),
    );
  }

  PrintableLabel? _renderLabel(BarcodeLabel label) {
    try {
      final barcode = _barcodeFor(label.barcodeType);
      if (barcode == null || !barcode.isValid(label.barcode)) return null;
      final svg = barcode.toSvg(
        label.barcode,
        width: BarcodeLabelLimits.svgWidth,
        height: BarcodeLabelLimits.svgHeight,
        drawText: false,
        fullSvg: true,
      );
      final name = (label.productName ?? productName)?.trim();
      final sku = label.sku.trim();
      final color = label.colorName?.trim();
      final size = label.sizeName?.trim();
      final lines = <String>[];
      final ltrLineIndexes = <int>{};
      if (name != null && name.isNotEmpty) lines.add(name);
      if (sku.isNotEmpty) {
        ltrLineIndexes.add(lines.length);
        lines.add(sku);
      }
      if ((color?.isNotEmpty ?? false) || (size?.isNotEmpty ?? false)) {
        lines.add([
          if (color?.isNotEmpty ?? false) color,
          if (size?.isNotEmpty ?? false) size,
        ].join(' / '));
      }
      return PrintableLabel(
        barcodeSvg: svg,
        caption: label.barcode,
        lines: lines,
        ltrLineIndexes: ltrLineIndexes,
      );
    } on BarcodeException {
      return null;
    }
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
