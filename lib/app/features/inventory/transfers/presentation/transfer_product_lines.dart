import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import '../../adjustments/domain/count_catalog.dart';
import '../domain/transfer_failures.dart';
import 'transfer_keys.dart';

/// Uses catalog product IDs for display while retaining the original
/// document line identity for every edit, shipment and receipt.
class TransferProductLines<T> extends StatelessWidget {
  const TransferProductLines({
    super.key,
    required this.lines,
    required this.catalog,
    required this.recordId,
    required this.variantId,
    required this.quantity,
    required this.quantityLabel,
    required this.buildLine,
  });

  final List<T> lines;
  final CountCatalog catalog;
  final int Function(T) recordId, variantId;
  final Decimal Function(T) quantity;
  final AppKey quantityLabel;
  final Widget Function(BuildContext, T) buildLine;

  @override
  Widget build(BuildContext context) {
    final groups = <Object, List<T>>{};
    for (final line in lines) {
      final product = catalog.variants[variantId(line)]?.product;
      final key = product != null && product > 0 ? product : (recordId(line),);
      (groups[key] ??= []).add(line);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        if (groups.isEmpty) const AppText(TransferFailureKeys.noItems),
        for (final entry in groups.entries)
          _TransferProduct(
            key: ValueKey(entry.key),
            title:
                catalog.products[catalog
                    .variants[variantId(entry.value.first)]
                    ?.product] ??
                catalog.variants[variantId(entry.value.first)]?.name,
            fields: _fields(entry.value),
            initiallyExpanded: entry.value.length == 1,
            details: (context) => [
              for (final line in entry.value)
                KeyedSubtree(
                  key: ValueKey(recordId(line)),
                  child: buildLine(context, line),
                ),
            ],
          ),
      ],
    );
  }

  List<({AppKey label, Widget value})> _fields(List<T> group) {
    final units = {
      for (final line in group) catalog.variants[variantId(line)]?.unitId,
    };
    final unit = catalog.variants[variantId(group.first)]?.unit;
    if (group.length > 1 && (units.length != 1 || units.single == null)) {
      return [
        (label: TransferKeys.items, value: AppText.raw('${group.length}')),
      ];
    }
    final amount = group.fold(
      Decimal.zero,
      (sum, line) => sum + quantity(line),
    );
    return [
      (
        label: quantityLabel,
        value: AppText.raw(unit == null ? '$amount' : '$amount $unit'),
      ),
    ];
  }
}

class _TransferProduct extends StatefulWidget {
  const _TransferProduct({
    super.key,
    required this.title,
    required this.fields,
    required this.initiallyExpanded,
    required this.details,
  });

  final String? title;
  final List<({AppKey label, Widget value})> fields;
  final bool initiallyExpanded;
  final List<Widget> Function(BuildContext) details;

  @override
  State<_TransferProduct> createState() => _TransferProductState();
}

class _TransferProductState extends State<_TransferProduct> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final identity = widget.title == null
        ? const AppText(TransferKeys.unavailable)
        : AppText.raw(widget.title!, type: AppTextType.titleSmall);
    final adapter = sl.isRegistered<ProductLineDocumentAdapter>()
        ? sl<ProductLineDocumentAdapter>()
        : null;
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
              fields: widget.fields,
              expanded: _expanded,
              onToggle: () => setState(() => _expanded = !_expanded),
            ),
          if (_expanded || adapter == null) ...widget.details(context),
        ],
      ),
    );
  }
}
