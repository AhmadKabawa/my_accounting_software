import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

/// Controlled disclosure for a parent record. Only open records invoke the
/// detail builder; detail children do not participate in row selection or paging.
class DataRowExpansion<T> {
  const DataRowExpansion({required this.expandedIds, required this.builder});

  final Set<Object> expandedIds;
  final Widget Function(BuildContext context, T row) builder;

  Widget wrap(BuildContext context, Object id, T row, Widget parent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        parent,
        if (expandedIds.contains(id))
          Padding(
            padding: context.ui.padding.all(AppSpacing.sm),
            child: KeyedSubtree(
              key: ValueKey(('expanded', id)),
              child: Builder(builder: (context) => builder(context, row)),
            ),
          ),
      ],
    );
  }
}
