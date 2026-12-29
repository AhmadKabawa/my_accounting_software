import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosCartProduct extends StatefulWidget {
  const PosCartProduct({
    super.key,
    required this.adapter,
    required this.controller,
    required this.lines,
    required this.selected,
    required this.details,
  });
  final ProductLineDocumentAdapter adapter;
  final PosController controller;
  final List<PosLine> lines;
  final int? selected;
  final List<Widget> Function(BuildContext) details;
  @override
  State<PosCartProduct> createState() => _PosCartProductState();
}

class _PosCartProductState extends State<PosCartProduct> {
  late bool _expanded = widget.selected != null;

  @override
  void didUpdateWidget(covariant PosCartProduct oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != null && oldWidget.selected != widget.selected) {
      _expanded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    final quantity = lines.fold(
      Decimal.zero,
      (sum, line) => sum + line.quantity,
    );
    final prices = lines.map((line) => line.variant.price).toSet();
    final unitPrice = prices.length == 1 ? prices.single : null;
    final amounts = lines.map((line) => line.total).toList(growable: false);
    final currency = amounts.first.currencyId;
    final total = amounts.every((amount) => amount.currencyId == currency)
        ? Money.sum(currency, amounts)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.xs,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: context.ui.spacing.xs,
            children: [
              widget.adapter.invoiceLine(
                identity: lines.first.variant.title == null
                    ? const AppText(PosKeys.unknownProduct)
                    : AppText.raw(
                        lines.first.variant.title!,
                        type: AppTextType.titleSmall,
                      ),
                fields: [
                  (label: PosKeys.quantity, value: AppText.raw('$quantity')),
                  if (unitPrice != null)
                    (
                      label: PosKeys.unitPrice,
                      value: posMoney(widget.controller, unitPrice),
                    ),
                  if (total != null)
                    (
                      label: PosKeys.total,
                      value: posMoney(widget.controller, total),
                    ),
                ],
                expanded: _expanded,
                onToggle: () => setState(() => _expanded = !_expanded),
              ),
              if (!_expanded &&
                  lines.any((line) => line.quantity > line.variant.available))
                const AppText(PosKeys.lowStock, type: AppTextType.bodySmall),
            ],
          ),
        ),
        if (_expanded) ...widget.details(context),
      ],
    );
  }
}
