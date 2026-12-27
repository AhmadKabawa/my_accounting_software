import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_values.dart';

class SalesReceipt {
  const SalesReceipt(this.printer);
  final PrintDocumentService printer;

  Future<PrintDocumentOutcome> print(ComposedDocument document) =>
      printer.print(document);

  Future<bool> openPdf(ComposedDocument document) async {
    final rendered = await printer.preview(document);
    if (rendered.hasBlockingIssues) return false;
    final bytes = await printer.pdfEncoder.encode(rendered);
    return printer.systemTransport.openDialog(
      bytes,
      name: document.template.name,
    );
  }

  static ComposedDocument compose(
    BuildContext context,
    SalesHistoryDocument document, {
    required bool copy,
  }) {
    final row = document.row;
    final returns = row.refundMethod != null;
    String label(AppKey key) => key.tr(context: context);
    String amount(Money value) =>
        AmountFormatter.format(value, currency: row.currency);
    final title = label(returns ? SalesKeys.returnDocument : SalesKeys.invoice);
    final lines = [
      '$title · ${row.number}',
      if (copy) label(SalesKeys.copy),
      row.branch,
      if (row.cashier case final cashier?) cashier,
      if (row.customer case final customer?) customer,
      AppDateFormatter.format(
        row.date,
        localizations: MaterialLocalizations.of(context),
      ),
      if (returns) '${label(SalesKeys.originalInvoice)} · ${row.invoiceNumber}',
      if (document.invoiceCode case final code? when !returns) code,
      for (final item in document.lines) ...[
        [item.product, ?item.color, ?item.size, ?item.sku].join(' · '),
        '${item.quantity} × ${amount(item.price)} = ${amount(item.net)}',
        if (item.discount case final discount? when discount.isPositive)
          '${label(SalesKeys.discount)} · ${amount(discount)}',
        if (item.condition case final condition?)
          label(conditionLabel(condition)),
        if (item.reason case final reason?) reason,
      ],
      if (!returns) ...[
        '${label(SalesKeys.subtotal)} · ${amount(document.subtotal)}',
        '${label(SalesKeys.discount)} · ${amount(document.discount)}',
        '${label(SalesKeys.tax)} · ${amount(document.tax)}',
      ],
      '${label(SalesKeys.amount)} · ${amount(row.total)}',
      if (row.refundMethod case final method?) label(refundLabel(method)),
      for (final payment in document.payments)
        '${label(paymentMethod(payment))} · ${amount(payment.amount)}',
    ];
    return PrintComposer.compose(
      template: PrintTemplate(
        id: 'sales.receipt',
        name: title,
        kind: PrintTemplateKind.label,
        printerRole: PrinterRole.receipt,
        widthMm: 58,
        heightMm: null,
        schemaVersion: 1,
        margins: const PrintMargins(
          topMm: 3,
          bottomMm: 3,
          leftMm: 3,
          rightMm: 3,
        ),
        elements: const [
          PrintTextFieldElement(fieldId: 'receipt', fontSizePt: 9),
        ],
      ),
      records: [
        PrintRecord({'receipt': PrintTextValue(lines.join('\n'))}),
      ],
      registry: PrintFieldRegistry(const [
        PrintFieldDefinition(
          id: 'receipt',
          group: 'sales',
          type: PrintFieldType.text,
          labelKey: SalesKeys.printReceipt,
        ),
      ]),
    );
  }
}
