import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'sales_values.dart';

class SalesProductGroup extends StatefulWidget {
  const SalesProductGroup({
    super.key,
    required this.name,
    required this.lineCount,
    required this.children,
    this.total,
    this.selectedQuantities = const {},
  });

  final String name;
  final int lineCount;
  final List<Widget> children;
  final Widget? total;
  final Map<int, Decimal> selectedQuantities;

  @override
  State<SalesProductGroup> createState() => _SalesProductGroupState();
}

class _SalesProductGroupState extends State<SalesProductGroup> {
  late bool _expanded = widget.selectedQuantities.isNotEmpty;

  @override
  void didUpdateWidget(covariant SalesProductGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedQuantities.entries.any(
      (entry) =>
          entry.value >
          (oldWidget.selectedQuantities[entry.key] ?? Decimal.zero),
    )) {
      _expanded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final adapter = sl.isRegistered<ProductLineDocumentAdapter>()
        ? sl<ProductLineDocumentAdapter>()
        : null;
    final identity = AppText.raw(widget.name, type: AppTextType.titleMedium);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          if (adapter == null)
            identity
          else
            adapter.invoiceLine(
              identity: identity,
              fields: [
                (
                  label: SalesKeys.lineCount,
                  value: saleNumber(widget.lineCount.toString()),
                ),
                if (widget.total case final total?)
                  (label: SalesKeys.net, value: total),
              ],
              expanded: _expanded,
              onToggle: () => setState(() => _expanded = !_expanded),
            ),
          if (adapter == null && widget.total != null) widget.total!,
          if (adapter == null || _expanded) ...widget.children,
        ],
      ),
    );
  }
}
