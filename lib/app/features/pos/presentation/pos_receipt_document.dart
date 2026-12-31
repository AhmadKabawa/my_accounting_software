import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';



/// The barcode carries only the exact posted invoice number, never a
/// customer, amount, branch, or substituted identifier. Legacy or unsupported
/// numbers keep their printable text receipt rather than block reprinting.
ComposedDocument composePosReceiptDocument({
  required double widthMm,
  required String title,
  required List<String> lines,
  required String? invoiceNumber,
  List<ComposedElement>? rows,
}) {
  final barcode =
      invoiceNumber != null &&
          invoiceNumber.trim().isNotEmpty &&
          ScanInputNormalizer.normalize(invoiceNumber) == invoiceNumber &&
          !RegExp(r'[^\x20-\x7E]').hasMatch(invoiceNumber) &&
          BarcodeSymbology.code128.isValid(invoiceNumber)
      ? invoiceNumber
      : null;

  final body = rows == null
      ? printLine(lines.join('\n'), id: 'receipt')
      : receiptBody(rows);
  final elements = [
    body,
    if (barcode != null)
      ComposedElement(
        templateElement: const PrintBarcodeElement(
          fieldId: 'invoiceNumber', symbology: BarcodeSymbology.code128,
        ),
        value: PrintBarcodeValue(barcode),
      ),
  ];
  return ComposedDocument(
    useStationery: true,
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
      elements: elements.map((e) => e.templateElement).toList(),
    ),
    records: [ComposedRecord(elements)],
    issues: const [],
  );
}
