import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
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

  static String _native(SalesReceiptAmount value) =>
      AmountFormatter.format(value.amount, currency: value.currency);

  static ComposedDocument compose(
    BuildContext context,
    SalesHistoryDocument document, {
    required bool copy,
  }) {
    final row = document.row;
    final returns = row.refundMethod != null;
    final snapshot = document.receipt;
    String label(AppKey key) => key.tr(context: context);
    String amount(Money value) =>
        AmountFormatter.format(value, currency: row.currency);
    final title = label(returns ? SalesKeys.returnDocument : SalesKeys.invoice);
    final date = salesDateLabel(context, row.date);
    final body = receiptBody([
      printLine('$title · ${row.number}', id: 'title', size: PrintTypeScale.title, bold: true, align: PrintTextAlignment.center),
      if (copy) printLine(label(SalesKeys.copy)),
      printLine(snapshot?.branch ?? row.branch),
      if (snapshot?.cashier ?? row.cashier case final cashier?) printLine(cashier, id: 'operator'),
      if (snapshot?.customer ?? row.customer case final customer?) printLine(customer, id: 'customer'),
      printLine(date),
      if (returns) printLine('${label(SalesKeys.originalInvoice)} · ${row.invoiceNumber}'),
      if (document.invoiceCode case final code? when !returns) printLine(code),
      printRule(),
      if (snapshot != null)
        for (final item in snapshot.lines) ...[
          printLine([
            item.product,
            item.color,
            item.size,
            item.sku,
          ].whereType<String>().join(' · '), bold: true),
          printLine('${item.quantity} × ${amount(item.price)} = ${amount(item.net)}'),
        ]
      else
        for (final item in document.lines) ...[
          printLine([
            item.product,
            item.color,
            item.size,
            item.sku,
          ].whereType<String>().join(' · '), bold: true),
          printLine('${item.quantity} × ${amount(item.price)} = ${amount(item.net)}'),
          if (item.discount case final discount? when discount.isPositive)
            printLine('${label(SalesKeys.discount)} · ${amount(discount)}'),
          if (item.condition case final condition?)
            printLine(label(conditionLabel(condition))),
          if (item.reason case final reason?) printLine(reason),
        ],
      printRule(),
      if (!returns) ...[
        printLine('${label(SalesKeys.subtotal)} · ${amount(document.subtotal)}'),
        printLine('${label(SalesKeys.discount)} · ${amount(document.discount)}'),
        printLine('${label(SalesKeys.tax)} · ${amount(document.tax)}'),
        printLine('${label(SalesKeys.rounding)} · ${amount(document.rounding)}'),
      ],
      printRule(0.5),
      printLine('${label(SalesKeys.amount)} · ${amount(row.total)}', id: 'total', size: PrintTypeScale.emphasis, bold: true, align: PrintTextAlignment.center),
      printRule(0.5),
      if (row.refundMethod case final method?) printLine(label(refundLabel(method))),
      if (snapshot != null) ...[
        printLine('${label(SalesKeys.paidAmount)} · ${amount(snapshot.paid)}'),
        printLine('${label(SalesKeys.remainingBalance)} · ${amount(snapshot.remaining)}'),
        for (final tender in snapshot.tenders)
          printLine('${label(tenderMethod(tender.method))} · ${_native(tender.tender)} · ${amount(tender.settled)}'),
        if (snapshot.change case final change?)
          printLine('${label(SalesKeys.changeGiven)} · ${_native(change)}'),
      ] else
        for (final payment in document.payments)
          printLine('${label(paymentMethod(payment))} · ${amount(payment.amount)}'),
    ]);
    return ComposedDocument(
      useStationery: true,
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
        elements: [body.templateElement],
      ),
      records: [ComposedRecord([body])],
      issues: const [],
    );
  }
}
