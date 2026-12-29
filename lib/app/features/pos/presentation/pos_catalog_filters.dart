import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_final_models.dart';

class PosCatalogFilters extends StatelessWidget {
  const PosCatalogFilters({
    super.key,
    required this.categories,
    required this.selected,
    required this.pinned,
    required this.onCategory,
    required this.onPin,
    required this.onMoveFirst,
  });

  final List<PosCatalogCategory> categories;
  final int? selected;
  final List<int> pinned;
  final ValueChanged<int?> onCategory;
  final ValueChanged<int> onPin, onMoveFirst;

  @override
  Widget build(BuildContext context) {
    final ordered = [...categories]
      ..sort((a, b) {
        final aPin = pinned.indexOf(a.categoryId);
        final bPin = pinned.indexOf(b.categoryId);
        if (aPin >= 0 && bPin >= 0) return aPin.compareTo(bPin);
        if (aPin >= 0) return -1;
        if (bPin >= 0) return 1;
        final order = b.sold30d.compareTo(a.sold30d);
        return order != 0
            ? order
            : a.name.compareTo(b.name);
      });
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          AppButton(
            PosKeys.all,
            onPressed: () => onCategory(null),
            variant: selected == null
                ? AppButtonVariant.secondary
                : AppButtonVariant.outlined,
          ),
          for (final row in ordered.take(3)) ...[
            SizedBox(width: context.ui.spacing.xs),
            AppButton.raw(
              row.name,
              onPressed: () => onCategory(row.categoryId),
              variant: selected == row.categoryId
                  ? AppButtonVariant.secondary
                  : AppButtonVariant.outlined,
            ),
          ],
          if (ordered.isNotEmpty) ...[
            SizedBox(width: context.ui.spacing.xs),
            AppDropdownMenu(
              anchorBuilder: (context, toggle, open) => AppButton(
                PosKeys.more,
                onPressed: toggle,
                icon: AppIcons.more,
                variant: AppButtonVariant.outlined,
              ),
              children: [
                for (final row in ordered) ...[
                  AppDropdownItem.raw(
                    label: '${row.name} (${row.productCount})',
                    selected: row.categoryId == selected,
                    onPressed: () => onCategory(row.categoryId),
                  ),
                  if (pinned.contains(row.categoryId))
                    AppDropdownItem(
                      label: PosKeys.moveFirst,
                      onPressed: () => onMoveFirst(row.categoryId),
                    ),
                  AppDropdownItem(
                    label: pinned.contains(row.categoryId)
                        ? PosKeys.unpinCategory
                        : PosKeys.pinCategory,
                    onPressed: () => onPin(row.categoryId),
                    icon: AppIcons.pin,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
