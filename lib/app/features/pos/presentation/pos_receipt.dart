import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_divider/app_divider.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import '../domain/pos_keys.dart';
import 'localization/pos_counter_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'pos_widgets.dart';

part 'pos_posted_sale.part.dart';

class PosReceipt extends StatefulWidget {
  const PosReceipt({
    super.key,
    required this.controller,
    required this.printer,
    this.failed = false,
  });
  final PosController controller;
  final PrintDocumentService printer;
  final bool failed;
  @override
  State<PosReceipt> createState() => _PosReceiptState();
}

class _PosReceiptState extends State<PosReceipt> {
  PosController get c => widget.controller;
  PosJson get receipt => c.basket!.receipt!;
  int get currency => receipt['currency_id'] as int;
  bool printing = false;
  late bool printFailed = widget.failed;
  int? paper;
  @override
  void initState() {
    super.initState();
    c.paperWidth().then((value) {
      if (mounted) setState(() => paper = value);
    });
  }

  Future<void> _print(int width, {bool gift = false}) async {
    if (printing) return;
    setState(() {
      printing = true;
      printFailed = false;
    });
    try {
      final ok = await printPosSnapshot(
        context,
        c,
        widget.printer,
        receipt,
        width: width,
        gift: gift,
      );
      if (mounted)
        setState(() {
          printFailed = !ok;
          if (ok) paper = width;
        });
    } catch (_) {
      if (mounted) setState(() => printFailed = true);
    } finally {
      if (mounted) setState(() => printing = false);
    }
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(
        LogicalKeyboardKey.enter,
        includeRepeats: false,
      ): () {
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
                          paper == 58 ? PosKeys.print58 : PosKeys.print80,
                          icon: AppIcons.printer,
                          onPressed: printing || paper == null
                              ? null
                              : () => _print(paper!),
                        ),
                        AppDropdownMenu(
                          anchorBuilder: (context, toggle, open) => AppButton(
                            PosKeys.more,
                            icon: AppIcons.expand,
                            variant: AppButtonVariant.outlined,
                            onPressed: printing || paper == null
                                ? null
                                : toggle,
                          ),
                          children: [
                            AppDropdownItem(
                              label: paper == 58
                                  ? PosKeys.print80
                                  : PosKeys.print58,
                              onPressed: () => _print(paper == 58 ? 80 : 58),
                            ),
                            AppDropdownItem(
                              label: PosCounterKeys.gift,
                              onPressed: () => _print(paper!, gift: true),
                            ),
                          ],
                        ),
                        AppButton(
                          PosKeys.copyReceipt,
                          icon: AppIcons.copy,
                          onPressed: () => Clipboard.setData(
                            ClipboardData(
                              text: posPrintLines(
                                context,
                                c,
                                receipt,
                              ).join('\n'),
                            ),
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
