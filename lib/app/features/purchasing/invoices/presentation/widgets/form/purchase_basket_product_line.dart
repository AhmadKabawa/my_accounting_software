import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import '../../../domain/purchase_invoice_form.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../localization/purchase_entry_keys.dart';
import '../../localization/purchasing_invoice_keys.dart';
import '../purchase_invoice_values.dart';

class PurchaseBasketProductLine extends StatefulWidget {
  const PurchaseBasketProductLine({
    super.key,
    required this.lines,
    required this.warehouseNames,
    required this.currency,
    required this.enabled,
    required this.onEdit,
    required this.onRemoveProduct,
    required this.onRemoveLine,
  });

  final List<PurchaseFormLine> lines;
  final Map<int, String> warehouseNames;
  final PurchaseCurrencyOption? currency;
  final bool enabled;
  final VoidCallback? onEdit;
  final VoidCallback onRemoveProduct;
  final ValueChanged<PurchaseFormLine> onRemoveLine;

  @override
  State<PurchaseBasketProductLine> createState() =>
      _PurchaseBasketProductLineState();
}

class _PurchaseBasketProductLineState extends State<PurchaseBasketProductLine> {
  bool _expanded = false;

  Widget _amount(Money? value) => value == null
      ? const AppText(CommonKeys.noValue)
      : PurchaseAmountText(value, widget.currency);

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    final first = lines.first;
    final identity = AppText.raw(
      first.productName,
      type: AppTextType.titleSmall,
    );
    final currencyId = widget.currency?.id;
    final quantities = lines.fold(
      Decimal.zero,
      (sum, line) => sum + line.quantity,
    );
    final prices = {
      for (final line in lines)
        if (!line.needsCost) line.unitCost,
    };
    final totals = currencyId == null
        ? const <Money?>[]
        : [for (final line in lines) line.previewTotal(currencyId)];
    Widget unitCost() =>
        currencyId == null || lines.any((line) => line.needsCost)
        ? _amount(null)
        : prices.length == 1
        ? _amount(Money(prices.single, currencyId))
        : const AppText(PurchaseEntryKeys.variesByVariant);
    void toggle() => setState(() => _expanded = !_expanded);

    final hasProductScope =
        first.productId > 0 &&
        lines.every(
          (line) => line.productId == first.productId && line.variantId > 0,
        );
    final launcher = hasProductScope && sl.isRegistered<ProductTaskLauncher>()
        ? sl<ProductTaskLauncher>()
        : null;

    VoidCallback? openTask(ProductTaskLauncher target, String module) =>
        widget.enabled
        ? () => target.open(
            context,
            moduleId: module,
            productId: first.productId,
            scope: {for (final line in lines) line.variantId},
            readOnly: true,
          )
        : null;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          if (sl.isRegistered<ProductLineDocumentAdapter>())
            sl<ProductLineDocumentAdapter>().invoiceLine(
              identity: identity,
              fields: [
                (
                  label: PurchasingInvoiceKeys.quantity,
                  value: AppText.raw('$quantities'),
                ),
                (label: PurchasingInvoiceKeys.unitCost, value: unitCost()),
                (
                  label: PurchasingInvoiceKeys.total,
                  value: _amount(
                    currencyId != null && totals.every((value) => value != null)
                        ? Money.sum(currencyId, totals.whereType<Money>())
                        : null,
                  ),
                ),
              ],
              expanded: _expanded,
              onToggle: toggle,
            )
          else ...[
            identity,
            AppButton(PurchaseEntryKeys.variantDetails, onPressed: toggle),
          ],
          if (first.productId > 0 && widget.onEdit == null)
            const AppText(
              PurchaseEntryKeys.splitWarehouses,
              type: AppTextType.bodySmall,
            ),
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              if (launcher != null && launcher.canOpen('status'))
                AppIconButton(
                  AppIcons.products,
                  tooltipKey: PurchasingInvoiceKeys.productContext,
                  onPressed: openTask(launcher, 'status'),
                ),
              if (launcher != null && launcher.canOpenCost)
                AppIconButton(
                  AppIcons.costs,
                  tooltipKey: PurchasingInvoiceKeys.productCost,
                  onPressed: openTask(launcher, 'cost'),
                ),
              if (widget.onEdit != null)
                AppIconButton(
                  AppIcons.edit,
                  tooltipKey: PurchaseEntryKeys.editProduct,
                  onPressed: widget.enabled ? widget.onEdit : null,
                ),
              if (first.productId > 0)
                AppIconButton(
                  AppIcons.delete,
                  tooltipKey: PurchaseEntryKeys.removeProduct,
                  onPressed: widget.enabled ? widget.onRemoveProduct : null,
                ),
            ],
          ),
          if (_expanded)
            for (final line in lines)
              Row(
                key: ValueKey((line.variantId, line.warehouseId)),
                spacing: context.ui.spacing.sm,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText.raw(
                          '${line.variantLabel} · ${widget.warehouseNames[line.warehouseId] ?? line.warehouseId}',
                        ),
                        Wrap(
                          spacing: context.ui.spacing.xs,
                          children: [
                            AppText.raw('${line.quantity} ×'),
                            _amount(
                              line.needsCost || currencyId == null
                                  ? null
                                  : Money(line.unitCost, currencyId),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _amount(
                    currencyId == null ? null : line.previewTotal(currencyId),
                  ),
                  AppIconButton(
                    AppIcons.close,
                    tooltipKey: PurchaseEntryKeys.removeLine,
                    onPressed: widget.enabled
                        ? () => widget.onRemoveLine(line)
                        : null,
                  ),
                ],
              ),
        ],
      ),
    );
  }
}
