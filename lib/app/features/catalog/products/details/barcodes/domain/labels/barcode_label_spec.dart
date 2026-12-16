import 'package:accounting_software/app/core/platform/print/print.dart';

import 'barcode_label.dart';

/// Converts persisted barcode data into the shared, renderer-neutral contract.
final class BarcodeLabelSpec {
  const BarcodeLabelSpec._();

  static LabelSpec? from(
    BarcodeLabel label, {
    String? productName,
  }) {
    final symbology = BarcodeSymbology.tryParse(label.barcodeType);
    if (symbology == null || !symbology.isValid(label.barcode)) return null;

    final elements = <LabelElement>[];
    final name = (label.productName ?? productName)?.trim();
    if (name != null && name.isNotEmpty) {
      elements.add(LabelText(
        text: name,
        role: LabelTextRole.title,
        direction: LabelTextDirection.rtl,
        bold: true,
      ));
    }
    final sku = label.sku.trim();
    if (sku.isNotEmpty) {
      elements.add(LabelText(
        text: sku,
        role: LabelTextRole.code,
        direction: LabelTextDirection.ltr,
      ));
    }
    final attributes = [
      if (label.colorName?.trim().isNotEmpty ?? false) label.colorName!.trim(),
      if (label.sizeName?.trim().isNotEmpty ?? false) label.sizeName!.trim(),
    ];
    if (attributes.isNotEmpty) {
      elements.add(LabelText(
        text: attributes.join(' / '),
        role: LabelTextRole.subtitle,
        direction: LabelTextDirection.rtl,
      ));
    }
    elements.add(LabelBarcode(
      value: label.barcode,
      symbology: symbology,
      showValue: true,
    ));
    return LabelSpec(elements: elements);
  }
}
