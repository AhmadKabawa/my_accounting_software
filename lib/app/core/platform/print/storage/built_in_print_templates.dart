import '../device/printer_role.dart';
import '../label/barcode_symbology.dart';
import '../template/print_template.dart';

abstract final class BuiltInPrintTemplates {
  static final List<PrintTemplate> all = List.unmodifiable([
    PrintTemplate(
      id: 'builtin.label.50x30', name: 'Label 50 × 30', kind: PrintTemplateKind.label,
      printerRole: PrinterRole.label, widthMm: 50, heightMm: 30, schemaVersion: 1,
      margins: const PrintMargins(topMm: 1, rightMm: 1, bottomMm: 1, leftMm: 1),
      elements: const [
        PrintTextFieldElement(fieldId: 'name', fontSizePt: 8, bold: true, alignment: PrintTextAlignment.center),
        PrintBarcodeElement(fieldId: 'barcode', symbology: BarcodeSymbology.code128, heightMm: 12),
        PrintTextFieldElement(fieldId: 'barcode', fontSizePt: 7, alignment: PrintTextAlignment.center),
      ],
    ),
    PrintTemplate(
      id: 'builtin.price.70x50', name: 'Price tag 70 × 50', kind: PrintTemplateKind.priceTag,
      printerRole: PrinterRole.label, widthMm: 70, heightMm: 50, schemaVersion: 1,
      margins: const PrintMargins(topMm: 2, rightMm: 2, bottomMm: 2, leftMm: 2),
      elements: const [
        PrintTextFieldElement(fieldId: 'name', fontSizePt: 12, bold: true, alignment: PrintTextAlignment.center),
        PrintTextFieldElement(fieldId: 'price', fontSizePt: 16, bold: true, alignment: PrintTextAlignment.center),
        PrintBarcodeElement(fieldId: 'barcode', symbology: BarcodeSymbology.code128, heightMm: 16),
      ],
    ),
    PrintTemplate(
      id: 'builtin.sheet.a4', name: 'A4 sheet', kind: PrintTemplateKind.sheet,
      printerRole: PrinterRole.document, widthMm: 210, heightMm: 297, schemaVersion: 1,
      margins: const PrintMargins(topMm: 5, rightMm: 5, bottomMm: 5, leftMm: 5),
      elements: const [
        PrintTextFieldElement(fieldId: 'name', fontSizePt: 12, bold: true, alignment: PrintTextAlignment.center),
        PrintTextFieldElement(fieldId: 'price', fontSizePt: 14, bold: true, alignment: PrintTextAlignment.center),
        PrintBarcodeElement(fieldId: 'barcode', symbology: BarcodeSymbology.code128, heightMm: 18),
      ],
    ),
  ]);
}