import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import '../../domain/purchase_invoice_print_data.dart';
import '../localization/purchasing_invoice_keys.dart';

abstract final class PurchaseInvoicePrintComposer {
  static const _linesPerPage = 12;
  static ComposedDocument compose(PurchaseInvoicePrintData data, {
    required String title, required String missingRate, required String unknownRateTime,
  }) {
    final native = data.currencies[data.native]!;
    final totals = [
      PrintMoneyValue(data.total, native).format(),
      for (final t in data.totals)
        if (t.currencyId != data.native)
          t.money == null ? '${data.currencies[t.currencyId]?.label}: $missingRate'
          : PrintMoneyValue(t.money!, data.currencies[t.currencyId]!,
            approximate: t.approximate, rateAt: t.rateAt ?? unknownRateTime).formatForPrint(),
    ];
    final lines = [
      for (final line in data.lines)
        '${line.sku} · ${line.name} · ${line.quantity} × ${AmountFormatter.format(line.unitCost, currency: native)} = ${AmountFormatter.format(line.total, currency: native)}',
    ];
    final pages = <PrintRecord>[];
    for (var i = 0; i < lines.length || i == 0; i += _linesPerPage) {
      final last = i + _linesPerPage >= lines.length;
      pages.add(PrintRecord({
        'heading': PrintTextValue('$title · ${data.number} · ${data.date}'),
        'supplier': PrintTextValue(data.supplier),
        'items': PrintListValue(lines.skip(i).take(_linesPerPage)),
        if (last) 'subtotal': PrintMoneyValue(data.subtotal, native),
        if (last) 'discount': PrintMoneyValue(data.discount, native),
        if (last) 'tax': PrintMoneyValue(data.tax, native),
        if (last) 'totals': PrintListValue(totals),
      }));
    }
    final registry = PrintFieldRegistry(const [
      PrintFieldDefinition(id:'heading', group:'invoice', type:PrintFieldType.text, labelKey:PurchasingInvoiceKeys.title),
      PrintFieldDefinition(id:'supplier', group:'invoice', type:PrintFieldType.text, labelKey:PurchasingInvoiceKeys.supplier),
      PrintFieldDefinition(id:'items', group:'invoice', type:PrintFieldType.list, labelKey:PurchasingInvoiceKeys.quantity),
      PrintFieldDefinition(id:'subtotal', group:'invoice', type:PrintFieldType.money, labelKey:PurchasingInvoiceKeys.subtotal),
      PrintFieldDefinition(id:'discount', group:'invoice', type:PrintFieldType.money, labelKey:PurchasingInvoiceKeys.discount),
      PrintFieldDefinition(id:'tax', group:'invoice', type:PrintFieldType.money, labelKey:PurchasingInvoiceKeys.tax),
      PrintFieldDefinition(id:'totals', group:'invoice', type:PrintFieldType.list, labelKey:PurchasingInvoiceKeys.total),
    ]);
    return PrintComposer.compose(
      template: PrintTemplate(
        id: 'builtin.purchase.a4', name: title, kind: PrintTemplateKind.sheet,
        printerRole: PrinterRole.document, widthMm: 210, heightMm: 297, schemaVersion: 1,
        margins: const PrintMargins(topMm: 10, bottomMm: 10, leftMm: 10, rightMm: 10),
        sheet: const PrintSheetLayout(columns: 1, rows: 1, cellWidthMm: 190, cellHeightMm: 277),
        elements: const [
          PrintTextFieldElement(fieldId:'heading', fontSizePt:14, bold:true),
          PrintTextFieldElement(fieldId:'supplier', fontSizePt:12),
          PrintDividerElement(),
          PrintTextFieldElement(fieldId:'items', fontSizePt:10),
          PrintDividerElement(),
          PrintTextFieldElement(fieldId:'subtotal', fontSizePt:10),
          PrintTextFieldElement(fieldId:'discount', fontSizePt:10),
          PrintTextFieldElement(fieldId:'tax', fontSizePt:10),
          PrintTextFieldElement(fieldId:'totals', fontSizePt:12, bold:true),
        ],
      ),
      records: pages, registry: registry,
    );
  }
}
