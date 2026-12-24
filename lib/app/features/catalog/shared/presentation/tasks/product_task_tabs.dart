import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import '../../domain/product_context.dart';
import 'product_identity_strip.dart';
import 'product_task_keys.dart';
import 'product_quick_actions.dart';

class ProductTaskTabs extends StatelessWidget {
  const ProductTaskTabs({
    super.key,
    required this.product,
    required this.ids,
    required this.actions,
    required this.selected,
    required this.revision,
    required this.busy,
    required this.onChanged,
  });

  final ProductContext product;
  final List<String> ids;
  final Map<String, AppKey> actions;
  final String selected;
  final int revision;
  final bool busy;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.xs,
    children: [
      Row(
        children: [
          Expanded(child: ProductIdentityStrip(product: product, compact: true)),
          if (actions.length > 1)
            AppMenu(
              key: const ValueKey('product-task-action-menu'),
              tooltipKey: ProductTaskKeys.quickActions,
              icon: AppIcons.more,
              enabled: !busy,
              entries: [
                for (final entry in actions.entries)
                  AppMenuEntry(
                    label: entry.value,
                    icon: productModuleIcon(entry.key),
                    enabled: entry.key != selected,
                    onSelected: () => onChanged(entry.key),
                  ),
              ],
            ),
        ],
      ),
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
