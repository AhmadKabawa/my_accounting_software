import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import '../../domain/product_context.dart';
import 'product_identity_strip.dart';
import 'product_task_keys.dart';

class ProductTaskTabs extends StatelessWidget {
  const ProductTaskTabs({
    super.key,
    required this.product,
    required this.ids,
    required this.selected,
    required this.revision,
    required this.busy,
    required this.onChanged,
  });

  final ProductContext product;
  final List<String> ids;
  final String selected;
  final int revision;
  final bool busy;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.xs,
    children: [
      ProductIdentityStrip(product: product, compact: true),
      if (ids.length > 1 && ids.contains(selected))
        IgnorePointer(
          ignoring: busy,
          child: AppTabs(
            key: ValueKey(revision),
            selectedIndex: ids.indexOf(selected),
            tabs: [
              for (final id in ids)
                AppTab.selector(
                  label: switch (id) {
                    'cost' => ProductTaskKeys.costTab,
                    'price' => ProductTaskKeys.price,
                    _ => ProductTaskKeys.history,
                  },
                ),
            ],
            onChanged: (index) {
              if (!busy) onChanged(ids[index]);
            },
          ),
        ),
    ],
  );
}
