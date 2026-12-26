import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosReceipt extends StatefulWidget {
  const PosReceipt({
    super.key,
    required this.controller,
    required this.printer,
  });
  final PosController controller;
  final PrintDocumentService printer;
  @override
  State<PosReceipt> createState() => _PosReceiptState();
}

class _PosReceiptState extends State<PosReceipt> {
  PosController get c => widget.controller;
  PosJson get receipt => c.basket!.receipt!;
  int get currency => receipt['currency_id'] as int;
  bool printing = false;
  bool printFailed = false;
  String amount(Object? value, int id) => AmountFormatter.format(
    Money.fromRaw(value, id),
    currency: posCurrency(c, id),
  );
  List<String> _lines(BuildContext context) => [
    '${PosKeys.receipt.tr(context: context)} · ${receipt['invoice_number']}',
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
    for (final item in posRows(receipt['items']))
      '${item['product_name'] ?? item['sku'] ?? PosKeys.unknownProduct.tr(context: context)} · ${item['color_name'] ?? ''} ${item['size_name'] ?? ''} · ${item['quantity']} × ${amount(item['unit_price'], currency)} = ${amount(item['total_price'], currency)}',
    '${PosKeys.tax.tr(context: context)}: ${amount(receipt['tax'], currency)}',
    '${PosKeys.rounding.tr(context: context)}: ${amount(receipt['rounding_amount'], currency)}',
    '${PosKeys.total.tr(context: context)}: ${amount(receipt['total_amount'], currency)}',
    '${PosKeys.paid.tr(context: context)}: ${amount(receipt['paid'], currency)}',
    '${PosKeys.remaining.tr(context: context)}: ${amount(receipt['remaining'], currency)}',
    for (final tender in posRows(receipt['tenders'] ?? []))
      '${posMethodKey(tender['method']).tr(context: context)}: ${amount(tender['amount'], tender['currency_id'] as int)} · ${PosKeys.equivalent.tr(context: context)}: ${amount(tender['settled'], currency)}',
    if (receipt['change'] case final Map<String, dynamic> v)
      '${PosKeys.change.tr(context: context)}: ${amount(v['amount'], v['currency_id'] as int)}',
  ];
  Future<void> _print(double width) async {
    if (printing) return;
    final lines = _lines(context);
    final title = PosKeys.receipt.tr(context: context);
    setState(() {
      printing = true;
      printFailed = false;
    });
    try {
      // Exactly one logical receipt. The shared renderer measures its
      // contents, retaining the selected physical roll width.
      final document = PrintComposer.compose(
        template: PrintTemplate(
          id: 'builtin.pos.receipt.${width.toInt()}',
          name: title,
          kind: PrintTemplateKind.label,
          printerRole: PrinterRole.receipt,
          widthMm: width,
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
            group: 'pos',
            type: PrintFieldType.text,
            labelKey: PosKeys.receipt,
          ),
        ]),
      );
      final result = await widget.printer.print(document);
      if (mounted)
        setState(
          () => printFailed =
              result is! Sent &&
              result is! DialogOpened &&
              result is! Cancelled,
        );
    } catch (_) {
      if (mounted) setState(() => printFailed = true);
    } finally {
      if (mounted) setState(() => printing = false);
    }
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.enter): () {
        if (!printing) c.newSale();
      },
    },
    child: Focus(
      autofocus: true,
      child: ListView(
        children: [
          AppText(PosKeys.receipt, type: AppTextType.headlineMedium),
          AppText.raw(
            receipt['invoice_number'].toString(),
            type: AppTextType.docCode,
          ),
          context.ui.spacing.gap(AppSpacing.md),
          const AppText(PosKeys.total),
          posMoney(
            c,
            Money.fromRaw(receipt['total_amount'], currency),
            large: true,
          ),
          const AppText(PosKeys.paid),
          posMoney(c, Money.fromRaw(receipt['paid'], currency)),
          const AppText(PosKeys.remaining),
          posMoney(c, Money.fromRaw(receipt['remaining'], currency)),
          if (receipt['change'] case final Map<String, dynamic> v) ...[
            const AppText(PosKeys.change),
            posMoney(
              c,
              Money.fromRaw(v['amount'], v['currency_id'] as int),
              large: true,
            ),
          ],
          if (printFailed) const AppText(PosKeys.receiptSaved),
          if (printing) const Center(child: AppLoadingIndicator()),
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.sm,
            children: [
              AppButton(
                PosKeys.print80,
                onPressed: printing ? null : () => _print(80),
              ),
              AppButton(
                PosKeys.print58,
                onPressed: printing ? null : () => _print(58),
              ),
              AppButton(
                PosKeys.copyReceipt,
                onPressed: () => Clipboard.setData(
                  ClipboardData(text: _lines(context).join('\n')),
                ),
                variant: AppButtonVariant.outlined,
              ),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.md),
          PosAction(
            PosKeys.newSale,
            primary: true,
            large: true,
            onPressed: printing ? null : c.newSale,
          ),
        ],
      ),
    ),
  );
}
