import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';

import '../device/printer_role.dart';
import '../label/barcode_symbology.dart';
import '../template/print_template.dart';

abstract final class BuiltInPrintTemplates {
  static PrintTemplateKeys? nameKey(PrintTemplate template) =>
      switch (template.id) {
        'builtin.label.50x30' => PrintTemplateKeys.label50x30,
        'builtin.price.70x50' => PrintTemplateKeys.priceTag70x50,
        'builtin.calibration.print' => PrintTemplateKeys.test,
        'builtin.sheet.a4.twoColumns' => PrintTemplateKeys.sheetA4TwoColumns,
        'builtin.sheet.a4' => PrintTemplateKeys.sheetA4,
        _ =>
          PrintTemplateKeys.values
              .where((key) => key.key == template.name)
              .firstOrNull,
      };

  static final List<PrintTemplate> all = List.unmodifiable([
    PrintTemplate(
      id: 'builtin.label.50x30',
      name: PrintTemplateKeys.label50x30.key,
      kind: PrintTemplateKind.label,
      printerRole: PrinterRole.label,
      widthMm: 50,
      heightMm: 30,
      schemaVersion: 1,
      margins: const PrintMargins(topMm: 1, rightMm: 1, bottomMm: 1, leftMm: 1),
      elements: const [
        PrintTextFieldElement(
          fieldId: 'sku',
          fontSizePt: 8,
          bold: true,
          alignment: PrintTextAlignment.center,
        ),
        PrintBarcodeElement(
          fieldId: 'barcode',
          symbology: BarcodeSymbology.code128,
          showValue: false,
          heightMm: 12,
        ),
        PrintTextFieldElement(
          fieldId: 'barcode',
          fontSizePt: 7,
          alignment: PrintTextAlignment.center,
        ),
      ],
    ),
    PrintTemplate(
      id: 'builtin.price.70x50',
      name: PrintTemplateKeys.priceTag70x50.key,
      kind: PrintTemplateKind.priceTag,
      printerRole: PrinterRole.label,
      widthMm: 70,
      heightMm: 50,
      schemaVersion: 1,
      margins: const PrintMargins(topMm: 2, rightMm: 2, bottomMm: 2, leftMm: 2),
      elements: const [
        PrintTextFieldElement(fieldId: 'productName', fontSizePt: 10, bold: true, alignment: PrintTextAlignment.center, priority: 10),
        PrintTwoColumnRowElement(
          left: PrintTextFieldElement(fieldId: 'color', fontSizePt: 8, bold: false, alignment: PrintTextAlignment.center, priority: 4),
          right: PrintTextFieldElement(fieldId: 'size', fontSizePt: 8, bold: true, alignment: PrintTextAlignment.center, priority: 5),
        ),
        PrintDividerElement(thicknessMm: 0.3),
        PrintTextFieldElement(fieldId: 'previousPrice', fontSizePt: 8, bold: false, alignment: PrintTextAlignment.center, priority: 10),
        PrintTextFieldElement(fieldId: 'price', fontSizePt: 16, bold: true, alignment: PrintTextAlignment.center, priority: 10),
        PrintBarcodeElement(fieldId: 'barcode', symbology: BarcodeSymbology.code128, heightMm: 9),
      ],
    ),
    PrintTemplate(
      id: 'builtin.specs.70x100',
      name: PrintTemplateKeys.specs70x100.key,
      kind: PrintTemplateKind.label,
      printerRole: PrinterRole.label,
      widthMm: 70,
      heightMm: 100,
      schemaVersion: 1,
      margins: const PrintMargins(topMm: 2, rightMm: 2, bottomMm: 2, leftMm: 2),
      elements: const [
        PrintTextFieldElement(fieldId: 'brand', fontSizePt: 10, bold: true, alignment: PrintTextAlignment.center, priority: 10),
        PrintTextFieldElement(fieldId: 'productName', fontSizePt: 12, bold: true, alignment: PrintTextAlignment.center, priority: 10),
        PrintTwoColumnRowElement(
          left: PrintTextFieldElement(fieldId: 'modelCode', fontSizePt: 8, bold: false, alignment: PrintTextAlignment.center, priority: 10),
          right: PrintTextFieldElement(fieldId: 'sku', fontSizePt: 8, bold: false, alignment: PrintTextAlignment.center, priority: 10),
        ),
        PrintDividerElement(thicknessMm: 0.55),
        PrintTwoColumnRowElement(
          left: PrintTextFieldElement(fieldId: 'color', fontSizePt: 10, bold: true, alignment: PrintTextAlignment.center, priority: 10),
          right: PrintTextFieldElement(fieldId: 'size', fontSizePt: 12, bold: true, alignment: PrintTextAlignment.center, priority: 10),
        ),
        PrintDividerElement(thicknessMm: 0.2),
        PrintTextFieldElement(fieldId: 'materials', fontSizePt: 9, bold: false, alignment: PrintTextAlignment.center, priority: 10),
        PrintTextFieldElement(fieldId: 'fabrics', fontSizePt: 9, bold: false, alignment: PrintTextAlignment.center, priority: 10),
        PrintTextFieldElement(fieldId: 'care', fontSizePt: 8, bold: false, alignment: PrintTextAlignment.center, priority: 10),
        PrintTextFieldElement(fieldId: 'origin', fontSizePt: 8, bold: false, alignment: PrintTextAlignment.center, priority: 10),
        PrintDividerElement(thicknessMm: 0.3),
        PrintBarcodeElement(fieldId: 'barcode', symbology: BarcodeSymbology.code128, heightMm: 13),
      ],
    ),
    PrintTemplate(
      id: 'builtin.calibration.print',
      name: PrintTemplateKeys.test.key,
      kind: PrintTemplateKind.label,
      printerRole: PrinterRole.label,
      widthMm: 100,
      heightMm: 150,
      schemaVersion: 1,
      margins: const PrintMargins(topMm: 3, rightMm: 3, bottomMm: 3, leftMm: 3),
      elements: const [
        PrintStaticTextElement(
          'PRINT CALIBRATION — 100 × 150 mm',
          fontSizePt: 10,
          bold: true,
        ),
        PrintStaticTextElement(
          'X ruler (mm): 0 | 10 | 20 | 30 | 40 | 50 | 60 | 70 | 80 | 90 | 100',
          fontSizePt: 7,
        ),
        PrintStaticTextElement(
          'Y ruler (mm): 0 | 10 | 20 | 30 | 40 | 50 | 60 | 70 | 80 | 90 | 100 | 110 | 120 | 130 | 140 | 150',
          fontSizePt: 7,
        ),
        PrintStaticTextElement(
          'Offset reference: X = 0 mm   Y = 0 mm',
          fontSizePt: 8,
        ),
        PrintStaticTextElement(
          'Reference box: 50 × 30 mm  [+----------------+]',
          fontSizePt: 8,
        ),
        PrintStaticTextElement(
          'Reference box: 70 × 50 mm  [+----------------------+]',
          fontSizePt: 8,
        ),
        PrintStaticTextElement(
          'Arabic / RTL: اختبار الطباعة العربية ١٢٣٤٥',
          fontSizePt: 9,
        ),
        PrintStaticTextElement(
          'Latin / Western digits: ABC-12345 / 67890',
          fontSizePt: 8,
        ),
        PrintStaticTextElement('Code 128 — bar height 5 mm', fontSizePt: 7),
        PrintBarcodeElement(
          fieldId: 'barcode',
          symbology: BarcodeSymbology.code128,
          showValue: true,
          heightMm: 5,
        ),
        PrintStaticTextElement('Code 128 — bar height 7 mm', fontSizePt: 7),
        PrintBarcodeElement(
          fieldId: 'barcode',
          symbology: BarcodeSymbology.code128,
          showValue: true,
          heightMm: 7,
        ),
        PrintStaticTextElement('Code 128 — bar height 9 mm', fontSizePt: 7),
        PrintBarcodeElement(
          fieldId: 'barcode',
          symbology: BarcodeSymbology.code128,
          showValue: true,
          heightMm: 9,
        ),
        PrintStaticTextElement(
          'Measure printed width / height and record X/Y offsets.',
          fontSizePt: 7,
        ),
      ],
    ),
    PrintTemplate(
      id: 'builtin.sheet.a4.twoColumns',
      name: PrintTemplateKeys.sheetA4TwoColumns.key,
      kind: PrintTemplateKind.sheet,
      printerRole: PrinterRole.document,
      widthMm: 210,
      heightMm: 297,
      schemaVersion: 1,
      margins: const PrintMargins(topMm: 5, bottomMm: 5, leftMm: 5, rightMm: 5),
      sheet: const PrintSheetLayout(
        columns: 2,
        rows: 7,
        cellWidthMm: 99,
        cellHeightMm: 35,
        gapXMm: 2,
        gapYMm: 2,
        paddingMm: 3,
      ),
      elements: const [
        PrintTextFieldElement(
          fieldId: 'productName',
          fontSizePt: 9,
          bold: true,
          alignment: PrintTextAlignment.center,
          priority: 8,
        ),
        PrintTwoColumnRowElement(
          left: PrintTextFieldElement(
            fieldId: 'color',
            fontSizePt: 7,
            alignment: PrintTextAlignment.center,
          ),
          right: PrintTextFieldElement(
            fieldId: 'size',
            fontSizePt: 7,
            alignment: PrintTextAlignment.center,
          ),
        ),
        PrintTextFieldElement(
          fieldId: 'sku',
          fontSizePt: 7,
          alignment: PrintTextAlignment.center,
          priority: 6,
        ),
        PrintBarcodeElement(
          fieldId: 'barcode',
          symbology: BarcodeSymbology.code128,
          heightMm: 8,
        ),
        PrintTextFieldElement(
          fieldId: 'price',
          fontSizePt: 10,
          bold: true,
          alignment: PrintTextAlignment.center,
          priority: 10,
        ),
      ],
    ),
    PrintTemplate(
      id: 'builtin.sheet.a4',
      name: PrintTemplateKeys.sheetA4.key,
      kind: PrintTemplateKind.sheet,
      printerRole: PrinterRole.document,
      widthMm: 210,
      heightMm: 297,
      schemaVersion: 1,
      margins: const PrintMargins(),
      sheet: const PrintSheetLayout(
        columns: 3,
        rows: 8,
        cellWidthMm: 70,
        cellHeightMm: 37,
      ),
      elements: const [
        PrintTextFieldElement(
          fieldId: 'productName',
          fontSizePt: 12,
          bold: true,
          alignment: PrintTextAlignment.center,
          priority: 10,
        ),
        PrintTextFieldElement(
          fieldId: 'color',
          fontSizePt: 8,
          alignment: PrintTextAlignment.center,
          priority: 4,
        ),
        PrintTextFieldElement(
          fieldId: 'size',
          fontSizePt: 8,
          alignment: PrintTextAlignment.center,
          priority: 4,
        ),
        PrintTextFieldElement(
          fieldId: 'sku',
          fontSizePt: 8,
          alignment: PrintTextAlignment.center,
          priority: 6,
        ),
        PrintBarcodeElement(
          fieldId: 'barcode',
          symbology: BarcodeSymbology.code128,
          heightMm: 14,
        ),
        PrintTextFieldElement(
          fieldId: 'price',
          fontSizePt: 14,
          bold: true,
          alignment: PrintTextAlignment.center,
          priority: 10,
        ),
        PrintTextFieldElement(
          fieldId: 'priceAll',
          fontSizePt: 6,
          alignment: PrintTextAlignment.center,
          priority: 1,
        ),
      ],
    ),
  ]);
}
