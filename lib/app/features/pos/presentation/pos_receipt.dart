import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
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
    if (receipt['trade_name'] case final String name) name,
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
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: AppComponentSize.formContentWidth.of(context),
          ),
          child: ListView(
            padding: EdgeInsets.symmetric(vertical: context.ui.spacing.sm),
            children: [
              AppCard(
                padding: AppSpacing.md,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const AppIcon(
                          AppIcons.success,
                          size: AppIconSize.lg,
                          tone: AppIconTone.success,
                        ),
                        SizedBox(width: context.ui.spacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const AppText(
                                PosKeys.receipt,
                                type: AppTextType.headlineMedium,
                              ),
                              AppText.raw(
                                receipt['invoice_number'].toString(),
                                type: AppTextType.docCode,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (receipt['trade_name'] case final String name)
                      AppText.raw(name, type: AppTextType.titleMedium),
                    if (receipt['branch_name'] case final String branch)
                      AppText.raw(branch, type: AppTextType.bodySmall),
                    context.ui.spacing.gap(AppSpacing.md),
                    const AppDivider(),
                    context.ui.spacing.gap(AppSpacing.md),
                    PosSummaryRow(
                      label: PosKeys.total,
                      labelType: AppTextType.titleMedium,
                      value: posMoney(
                        c,
                        Money.fromRaw(receipt['total_amount'], currency),
                        large: true,
                      ),
                    ),
                    context.ui.spacing.gap(AppSpacing.sm),
                    PosSummaryRow(
                      label: PosKeys.paid,
                      value: posMoney(
                        c,
                        Money.fromRaw(receipt['paid'], currency),
                      ),
                    ),
                    context.ui.spacing.gap(AppSpacing.sm),
                    PosSummaryRow(
                      label: PosKeys.remaining,
                      value: posMoney(
                        c,
                        Money.fromRaw(receipt['remaining'], currency),
                      ),
                    ),
                    if (receipt['change']
                        case final Map<String, dynamic> v) ...[
                      context.ui.spacing.gap(AppSpacing.sm),
                      const AppDivider(),
                      context.ui.spacing.gap(AppSpacing.sm),
                      PosSummaryRow(
                        label: PosKeys.change,
                        labelType: AppTextType.titleMedium,
                        value: posMoney(
                          c,
                          Money.fromRaw(v['amount'], v['currency_id'] as int),
                          large: true,
                        ),
                      ),
                    ],
                    if (printFailed) ...[
                      context.ui.spacing.gap(AppSpacing.md),
                      const InlineBanner(
                        messageKey: PosKeys.receiptSaved,
                        variant: InlineBannerVariant.warning,
                        selectable: false,
                      ),
                    ],
                    if (printing) ...[
                      context.ui.spacing.gap(AppSpacing.sm),
                      const Center(child: AppLoadingIndicator()),
                    ],
                    context.ui.spacing.gap(AppSpacing.md),
                    Wrap(
                      spacing: context.ui.spacing.sm,
                      runSpacing: context.ui.spacing.sm,
                      children: [
                        AppButton(
                          PosKeys.print80,
                          icon: AppIcons.sale,
                          onPressed: printing ? null : () => _print(80),
                          variant: AppButtonVariant.outlined,
                        ),
                        AppButton(
                          PosKeys.print58,
                          icon: AppIcons.sale,
                          onPressed: printing ? null : () => _print(58),
                          variant: AppButtonVariant.outlined,
                        ),
                        AppButton(
                          PosKeys.copyReceipt,
                          icon: AppIcons.copy,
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
                      icon: AppIcons.add,
                      primary: true,
                      large: true,
                      expand: true,
                      onPressed: printing ? null : c.newSale,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

