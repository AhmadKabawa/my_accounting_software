import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';

import '../domain/pos_keys.dart';

/// The barcode carries only the exact posted invoice number, never a
/// customer, amount, branch, or substituted identifier. Legacy or unsupported
/// numbers keep their printable text receipt rather than block reprinting.
ComposedDocument composePosReceiptDocument({
  required double widthMm,
  required String title,
  required List<String> lines,
  required String? invoiceNumber,
}) {
  final barcode =
      invoiceNumber != null &&
          invoiceNumber.trim().isNotEmpty &&
          ScanInputNormalizer.normalize(invoiceNumber) == invoiceNumber &&
          !RegExp(r'[^\x20-\x7E]').hasMatch(invoiceNumber) &&
          BarcodeSymbology.code128.isValid(invoiceNumber)
      ? invoiceNumber
      : null;

  return PrintComposer.compose(
    template: PrintTemplate(
      id: 'builtin.pos.receipt.${widthMm.toInt()}',
      name: title,
      kind: PrintTemplateKind.label,
      printerRole: PrinterRole.receipt,
      widthMm: widthMm,
      heightMm: null,
      schemaVersion: 1,
      margins: const PrintMargins(
        topMm: 3,
        bottomMm: 3,
        leftMm: 3,
        rightMm: 3,
      ),
      elements: [
        const PrintTextFieldElement(fieldId: 'receipt', fontSizePt: 9),
        if (barcode != null)
          const PrintBarcodeElement(
            fieldId: 'invoiceNumber',
            symbology: BarcodeSymbology.code128,
          ),
      ],
    ),
    records: [
      PrintRecord({
        'receipt': PrintTextValue(lines.join('\n')),
        if (barcode != null) 'invoiceNumber': PrintBarcodeValue(barcode),
      }),
    ],
    registry: PrintFieldRegistry(const [
      PrintFieldDefinition(
        id: 'receipt',
        group: 'pos',
        type: PrintFieldType.text,
        labelKey: PosKeys.receipt,
      ),
      PrintFieldDefinition(
        id: 'invoiceNumber',
        group: 'pos',
        type: PrintFieldType.barcode,
        labelKey: PosKeys.receipt,
        required: true,
      ),
    ]),
  );
}
