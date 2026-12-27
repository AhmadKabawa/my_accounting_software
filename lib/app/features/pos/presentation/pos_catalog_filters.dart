import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';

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

  final List<PosJson> categories;
  final int? selected;
  final List<int> pinned;
  final ValueChanged<int?> onCategory;
  final ValueChanged<int> onPin, onMoveFirst;

  @override
  Widget build(BuildContext context) {
    final ordered = [...categories]
      ..sort((a, b) {
        final aPin = pinned.indexOf(a['category_id'] as int);
        final bPin = pinned.indexOf(b['category_id'] as int);
        if (aPin >= 0 && bPin >= 0) return aPin.compareTo(bPin);
        if (aPin >= 0) return -1;
        if (bPin >= 0) return 1;
        final order = posDecimal(
          b['sold_30d'],
        ).compareTo(posDecimal(a['sold_30d']));
        return order != 0
            ? order
            : a['name'].toString().compareTo(b['name'].toString());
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
              row['name'].toString(),
              onPressed: () => onCategory(row['category_id'] as int),
              variant: selected == row['category_id']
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
                    label: '${row['name']} (${row['product_count']})',
                    selected: row['category_id'] == selected,
                    onPressed: () => onCategory(row['category_id'] as int),
                  ),
                  if (pinned.contains(row['category_id']))
                    AppDropdownItem(
                      label: PosKeys.moveFirst,
                      onPressed: () => onMoveFirst(row['category_id'] as int),
                    ),
                  AppDropdownItem(
                    label: pinned.contains(row['category_id'])
                        ? PosKeys.unpinCategory
                        : PosKeys.pinCategory,
                    onPressed: () => onPin(row['category_id'] as int),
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
