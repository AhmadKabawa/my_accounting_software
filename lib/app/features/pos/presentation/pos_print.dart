import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'localization/pos_counter_keys.dart';
import 'pos_controller.dart';
import 'pos_receipt_document.dart';
import 'pos_widgets.dart';

extension PosPaperPreference on PosController {
  StorageKey get _paperKey =>
      StorageKey('pos.paper.${shift!.cashierUserId}.${shift!.terminalId}');
  StorageKey get _printKey =>
      StorageKey('pos.autoprint.${shift!.cashierUserId}.${shift!.terminalId}');

  Future<bool> autoPrintEnabled() async =>
      await storage.read<String>(_printKey) != 'off';
  Future<void> rememberAutoPrint(bool enabled) =>
      storage.write(_printKey, enabled ? 'on' : 'off');
  Future<void> savePaper(int width) =>
      storage.write(_paperKey, width.toString());
  Future<int> paperWidth() async {
    try {
      return await storage.read<String>(_paperKey) == '58' ? 58 : 80;
    } catch (_) {
      return 80;
    }
  }

  Future<void> rememberPaper(int width) async {
    try {
      await storage.write(_paperKey, width.toString());
    } catch (_) {
      // A settings failure must never suggest resending a printed receipt.
    }
  }
}

List<String> posPrintLines(
  BuildContext context,
  PosController c,
  PosJson receipt, {
  bool draft = false,
  bool gift = false,
}) {
  final currency = receipt['currency_id'] as int;
  String amount(Object? value, int id) => AmountFormatter.format(
    Money.fromRaw(value, id),
    currency: posCurrency(c, id),
  );
  String priced(AppKey label, Object? value) =>
      [label.tr(context: context), amount(value, currency)].join(' · ');
  return [
    if (draft) PosCounterKeys.draft.tr(context: context),
    if (receipt['trade_name'] case final String name) name,
    if (!draft)
      [
        gift
            ? PosCounterKeys.gift.tr(context: context)
            : PosKeys.receipt.tr(context: context),
        receipt['invoice_number'],
      ].join(' · '),
    if (receipt['branch_name'] case final String branch)
      '${PosKeys.branch.tr(context: context)}: $branch',
    if (receipt['cashier_name'] case final String cashier)
      '${PosKeys.cashier.tr(context: context)}: $cashier',
    if (DateTime.tryParse(receipt['sale_date'].toString())
        case final DateTime date)
      AppDateFormatter.format(
        date,
        localizations: MaterialLocalizations.of(context),
      ),
    for (final item in posRows(receipt['items'])) ...[
      [
        item['product_name'] ??
            item['sku'] ??
            PosKeys.unknownProduct.tr(context: context),
        item['color_name'],
        item['size_name'],
      ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
      if (gift)
        [PosKeys.quantity.tr(context: context), item['quantity']].join(' · ')
      else ...[
        [item['quantity'], amount(item['unit_price'], currency)].join(' × '),
        if (posDecimal(item['discount'] ?? '0').sign > 0)
          priced(PosKeys.lineDiscount, item['discount']),
        priced(PosKeys.total, item['total_price']),
      ],
    ],
    if (!gift) ...[
      if (posDecimal(receipt['discount'] ?? '0').sign > 0)
        priced(PosCounterKeys.invoice, receipt['discount']),
      priced(PosKeys.tax, receipt['tax']),
      priced(PosKeys.rounding, receipt['rounding_amount']),
      priced(PosKeys.total, receipt['total_amount']),
      if (draft)
        PosCounterKeys.draft.tr(context: context)
      else ...[
        priced(PosKeys.paid, receipt['paid']),
        priced(PosKeys.remaining, receipt['remaining']),
        for (final tender in posRows(receipt['tenders'] ?? []))
          [
            posMethodKey(tender['method']).tr(context: context),
            amount(tender['amount'], tender['currency_id'] as int),
            priced(PosKeys.equivalent, tender['settled']),
          ].join(' · '),
        if (receipt['change'] case final Map<String, dynamic> v)
          [
            PosKeys.change.tr(context: context),
            amount(v['amount'], v['currency_id'] as int),
          ].join(' · '),
      ],
    ],
  ];
}

Future<bool> printPosSnapshot(
  BuildContext context,
  PosController c,
  PrintDocumentService printer,
  PosJson snapshot, {
  bool draft = false,
  bool gift = false,
  int? width,
}) async {
  if (!c.inScope ||
      (draft && gift) ||
      snapshot['status'] != (draft ? 'DRAFT' : 'POSTED'))
    return false;
  final terminal = c.shift;
  final roll = width ?? await c.paperWidth();
  if (!context.mounted || !c.inScope || terminal != c.shift) return false;
  final AppKey title = draft
      ? PosCounterKeys.draft
      : gift
      ? PosCounterKeys.gift
      : PosKeys.receipt;
  final number = snapshot['invoice_number'];
  final result = await printer.print(
    composePosReceiptDocument(
      widthMm: roll == 58 ? 58 : 80,
      title: title.tr(context: context),
      lines: posPrintLines(context, c, snapshot, draft: draft, gift: gift),
      invoiceNumber: !draft && number is String ? number : null,
    ),
  );
  if (result is Cancelled) return true;
  if (result is! Sent && result is! DialogOpened) return false;
  if (width != null && c.inScope && terminal == c.shift)
    await c.rememberPaper(width);
  return true;
}
