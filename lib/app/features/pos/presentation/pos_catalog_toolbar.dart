import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import '../domain/pos_keys.dart';
import 'localization/pos_counter_keys.dart';
import 'pos_catalog_preferences.dart';

class PosCatalogToolbar extends StatelessWidget {
  const PosCatalogToolbar({
    super.key,
    required this.prefs,
    required this.available,
    required this.favoritesOnly,
    required this.onAvailable,
    required this.onSort,
    required this.onFavorites,
    required this.onView,
    required this.onExpand,
  });
  final PosCatalogPreferences prefs;
  final bool available, favoritesOnly;
  final VoidCallback onExpand, onAvailable, onSort, onFavorites;
  final ValueChanged<PosCatalogView> onView;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        AppButton(
          PosKeys.available,
          size: AppButtonSize.small,
          icon: AppIcons.warehouses,
          onPressed: onAvailable,
          variant: available
              ? AppButtonVariant.secondary
              : AppButtonVariant.outlined,
        ),
        SizedBox(width: context.ui.spacing.xs),
        AppButton(
          PosKeys.bestSelling,
          size: AppButtonSize.small,
          icon: AppIcons.sort,
          onPressed: onSort,
          variant: prefs.bestSelling
              ? AppButtonVariant.secondary
              : AppButtonVariant.outlined,
        ),
        SizedBox(width: context.ui.spacing.xs),
        AppButton(
          PosKeys.favorites,
          size: AppButtonSize.small,
          icon: AppIcons.starOutline,
          onPressed: onFavorites,
          variant: favoritesOnly
              ? AppButtonVariant.secondary
              : AppButtonVariant.outlined,
        ),
        SizedBox(width: context.ui.spacing.xs),
        AppButton(
          prefs.expanded ? PosCounterKeys.hideSizes : PosCounterKeys.showSizes,
          icon: AppIcons.expand,
          variant: prefs.expanded
              ? AppButtonVariant.secondary
              : AppButtonVariant.text,
          onPressed: onExpand,
        ),
        SizedBox(width: context.ui.spacing.xs),
        AppDropdownMenu(
          anchorBuilder: (context, toggle, open) => AppButton(
            PosKeys.catalogView,
            size: AppButtonSize.small,
            icon: AppIcons.gridView,
            onPressed: toggle,
            variant: AppButtonVariant.outlined,
          ),
          children: [
            for (final value in PosCatalogView.values)
              AppDropdownItem(
                label: switch (value) {
                  PosCatalogView.images => PosKeys.imageGrid,
                  PosCatalogView.compact => PosKeys.compactGrid,
                  PosCatalogView.list => PosKeys.listView,
                },
                selected: prefs.view == value,
                onPressed: () => onView(value),
              ),
          ],
        ),
      ],
    ),
  );
}
