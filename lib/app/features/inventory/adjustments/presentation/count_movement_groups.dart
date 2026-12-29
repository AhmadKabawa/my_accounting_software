import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import '../domain/count_catalog.dart';
import 'count_keys.dart';

/// Movement events remain individual records within a product disclosure.
class CountMovementGroups extends StatelessWidget {
  const CountMovementGroups({
    super.key,
    required this.catalog,
    required this.rows,
    required this.details,
  });

  final CountCatalog catalog;
  final List<Map<String, dynamic>> rows;
  final Widget Function(BuildContext, Map<String, dynamic>) details;

  @override
  Widget build(BuildContext context) {
    final groups = <Object, List<Map<String, dynamic>>>{};
    for (final (index, row) in rows.indexed) {
      final product = catalog.variants[row['variant_id']]?.product;
      final key = product != null && product > 0 ? product : (index,);
      (groups[key] ??= []).add(row);
    }
    final adapter = sl.isRegistered<ProductLineDocumentAdapter>()
        ? sl<ProductLineDocumentAdapter>()
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        for (final entry in groups.entries)
          if (entry.key is int && entry.value.length > 1)
            _MovementGroup(
              key: ValueKey(entry.key),
              name: catalog.products[entry.key],
              adapter: adapter,
              details: (context) => [
                for (final row in entry.value) details(context, row),
              ],
            )
          else
            for (final row in entry.value) details(context, row),
      ],
    );
  }
}

class _MovementGroup extends StatefulWidget {
  const _MovementGroup({
    super.key,
    required this.name,
    required this.adapter,
    required this.details,
  });

  final String? name;
  final ProductLineDocumentAdapter? adapter;
  final List<Widget> Function(BuildContext) details;

  @override
  State<_MovementGroup> createState() => _MovementGroupState();
}

class _MovementGroupState extends State<_MovementGroup> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final title = widget.name == null
        ? const AppText(CountKeys.product)
        : AppText.raw(widget.name!, type: AppTextType.titleSmall);
    final adapter = widget.adapter;
    if (adapter == null) {
      return AppCollapsible(
        header: title,
        child: Column(children: widget.details(context)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        adapter.stockCountLine(
          identity: title,
          expanded: _expanded,
          onToggle: () => setState(() => _expanded = !_expanded),
        ),
        if (_expanded) ...widget.details(context),
      ],
    );
  }
}
