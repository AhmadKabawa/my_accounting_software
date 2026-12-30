import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';

import '../../domain/purchase_return.dart';
import '../localization/return_keys.dart';
import 'return_document_product_line.dart';
import 'return_values.dart';

class ReturnPostedLines extends StatelessWidget {
  const ReturnPostedLines({
    super.key,
    required this.record,
    required this.lines,
    required this.showCosts,
    required this.allowMovement,
  });

  final PurchaseReturn record;
  final List<ReturnLine> lines;
  final bool showCosts;
  final bool allowMovement;

  @override
  Widget build(BuildContext context) {
    final groups = <Object, List<ReturnLine>>{};
    for (final line in lines) {
      final productId = line.productId;
      final key = productId != null && productId > 0
          ? productId
          : (line.invoiceItem,);
      (groups[key] ??= []).add(line);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        for (final group in groups.entries)
          _group(context, group.key, group.value),
      ],
    );
  }

  Widget _group(BuildContext context, Object key, List<ReturnLine> items) {
    final quantity = items.fold(
      Decimal.zero,
      (sum, item) => sum + item.quantity,
    );
    final unitCosts = items.map((item) => item.cost).toSet();
    final cost = unitCosts.length == 1 ? unitCosts.single : null;
    final values = items
        .map((item) => item.lineValue)
        .whereType<Money>()
        .toList();
    final total =
        values.length == items.length &&
            values.every((value) => value.currencyId == record.currencyId)
        ? Money.sum(record.currencyId, values)
        : null;
    return ReturnDocumentProductLine(
      key: ValueKey(key),
      name: items.first.product ?? items.first.label,
      fields: [
        (label: ReturnKeys.quantity, value: AppText.raw('$quantity')),
        if (showCosts && cost != null)
          (
            label: ReturnKeys.unitCost,
            value: returnAmount(cost, record.currencyCode, saved: true),
          ),
        if (showCosts && total != null)
          (
            label: ReturnKeys.value,
            value: returnAmount(total, record.currencyCode, saved: true),
          ),
      ],
      details: [
        for (final item in items) ...[
          ValueOrDash(value: item.label),
          ReturnField(
            ReturnKeys.quantity,
            AppText.raw(item.quantity.toString()),
          ),
          if (showCosts && item.cost != null)
            ReturnField(
              ReturnKeys.unitCost,
              returnAmount(item.cost, record.currencyCode, saved: true),
            ),
          if (allowMovement)
            AppButton(
              ReturnKeys.movement,
              variant: AppButtonVariant.outlined,
              onPressed: () =>
                  context.push(InventoryRoutes.historyPath(item.variantId)),
            ),
        ],
      ],
    );
  }
}
