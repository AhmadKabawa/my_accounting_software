import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_task_launcher.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/purchase_invoice.dart';
import '../localization/purchasing_invoice_keys.dart';
import 'purchase_invoice_values.dart';

class PurchaseInvoiceGroupedLines extends StatefulWidget {
  const PurchaseInvoiceGroupedLines({
    super.key,
    required this.invoice,
    required this.showCosts,
    required this.itemBuilder,
    this.groupActionsBuilder,
  });
  final PurchaseInvoice invoice;
  final bool showCosts;
  final Widget Function(BuildContext, PurchaseInvoiceItem) itemBuilder;
  final Widget Function(int productId, List<PurchaseInvoiceItem> items)?
  groupActionsBuilder;

  @override
  State<PurchaseInvoiceGroupedLines> createState() =>
      _PurchaseInvoiceGroupedLinesState();
}

class _PurchaseInvoiceGroupedLinesState
    extends State<PurchaseInvoiceGroupedLines> {
  final _expanded = <int>{};

  List<({AppKey label, Widget value})> _fields(
    List<PurchaseInvoiceItem> items,
  ) {
    final invoice = widget.invoice;
    final quantity = items.fold(
      Decimal.zero,
      (sum, item) => sum + item.quantity,
    );
    final costs = items.map((item) => item.unitCost).toSet();
    final totals = items
        .map((item) => item.totalCost)
        .whereType<Money>()
        .toList();
    final unitCost = costs.length == 1 ? costs.single : null;
    final total =
        totals.length == items.length &&
            totals.every((amount) => amount.currencyId == invoice.currencyId)
        ? Money.sum(invoice.currencyId, totals)
        : null;
    return [
      (label: PurchasingInvoiceKeys.quantity, value: AppText.raw('$quantity')),
      if (widget.showCosts) ...[
        (
          label: PurchasingInvoiceKeys.unitCost,
          value: unitCost == null
              ? const AppText(CommonKeys.noValue)
              : PurchaseAmountText(unitCost, invoice.currency),
        ),
        (
          label: PurchasingInvoiceKeys.total,
          value: total == null
              ? const AppText(CommonKeys.noValue)
              : PurchaseAmountText(total, invoice.currency),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final groups = <int, List<PurchaseInvoiceItem>>{};
    final unmatched = <PurchaseInvoiceItem>[];
    for (final item in widget.invoice.items) {
      final id = item.productId;
      if (id == null || id <= 0) {
        unmatched.add(item);
      } else {
        groups.putIfAbsent(id, () => []).add(item);
      }
    }
    if (!sl.isRegistered<ProductLineDocumentAdapter>()) {
      return Column(
        spacing: context.ui.spacing.md,
        children: [
          for (final item in widget.invoice.items)
            widget.itemBuilder(context, item),
        ],
      );
    }
    final adapter = sl<ProductLineDocumentAdapter>();
    final launcher = sl.isRegistered<ProductTaskLauncher>()
        ? sl<ProductTaskLauncher>()
        : null;
    return Column(
      spacing: context.ui.spacing.md,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in groups.entries)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: context.ui.spacing.sm,
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: context.ui.spacing.md,
                  children: [
                    adapter.invoiceLine(
                      identity: AppText.raw(
                        entry.value
                                .map((item) => item.productName)
                                .whereType<String>()
                                .firstOrNull ??
                            '#${entry.key}',
                        type: AppTextType.titleSmall,
                      ),
                      fields: _fields(entry.value),
                      expanded: _expanded.contains(entry.key),
                      onToggle: () => setState(() {
                        if (!_expanded.remove(entry.key))
                          _expanded.add(entry.key);
                      }),
                    ),
                    if (launcher != null)
                      Wrap(
                        spacing: context.ui.spacing.sm,
                        runSpacing: context.ui.spacing.xs,
                        children: [
                          if (launcher.canOpen('status'))
                            AppButton(
                              PurchasingInvoiceKeys.productContext,
                              size: AppButtonSize.small,
                              variant: AppButtonVariant.text,
                              onPressed: () => launcher.open(
                                context,
                                productId: entry.key,
                                moduleId: 'status',
                                readOnly: true,
                                scope: entry.value
                                    .map((item) => item.variantId)
                                    .toSet(),
                              ),
                            ),
                          if (widget.showCosts && launcher.canOpenCost)
                            AppButton(
                              PurchasingInvoiceKeys.productCost,
                              size: AppButtonSize.small,
                              variant: AppButtonVariant.text,
                              onPressed: () => launcher.open(
                                context,
                                productId: entry.key,
                                moduleId: 'cost',
                                scope: entry.value
                                    .map((item) => item.variantId)
                                    .toSet(),
                              ),
                            ),
                        ],
                      ),
                    if (widget.groupActionsBuilder case final buildActions?)
                      buildActions(entry.key, entry.value),
                  ],
                ),
              ),
              if (_expanded.contains(entry.key))
                for (final item in entry.value)
                  widget.itemBuilder(context, item),
            ],
          ),
        for (final item in unmatched) widget.itemBuilder(context, item),
      ],
    );
  }
}
