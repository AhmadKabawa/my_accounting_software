import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import '../domain/pos_keys.dart';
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
  });
  final PosCatalogPreferences prefs;
  final bool available, favoritesOnly;
  final VoidCallback onAvailable, onSort, onFavorites;
  final ValueChanged<PosCatalogView> onView;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        AppButton(
          PosKeys.available,
          size: AppButtonSize.small,
          onPressed: onAvailable,
          variant: available
              ? AppButtonVariant.secondary
              : AppButtonVariant.outlined,
        ),
        SizedBox(width: context.ui.spacing.xs),
        AppButton(
          PosKeys.bestSelling,
          size: AppButtonSize.small,
          onPressed: onSort,
          variant: prefs.bestSelling
              ? AppButtonVariant.secondary
              : AppButtonVariant.outlined,
        ),
        SizedBox(width: context.ui.spacing.xs),
        AppButton(
          PosKeys.favorites,
          size: AppButtonSize.small,
          icon: favoritesOnly ? AppIcons.star : AppIcons.starOutline,
          onPressed: onFavorites,
          variant: favoritesOnly
              ? AppButtonVariant.secondary
              : AppButtonVariant.outlined,
        ),
      ],
    ),
  );

  Widget viewSwitcher() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final value in PosCatalogView.values)
        Semantics(
          selected: prefs.view == value,
          child: AppIconButton(
            switch (value) {
              PosCatalogView.images => AppIcons.gridView,
              PosCatalogView.compact => AppIcons.cardView,
              PosCatalogView.list => AppIcons.tableView,
            },
            tooltipKey: switch (value) {
              PosCatalogView.images => PosKeys.imageGrid,
              PosCatalogView.compact => PosKeys.compactGrid,
              PosCatalogView.list => PosKeys.listView,
            },
            size: AppButtonSize.small,
            variant: prefs.view == value
                ? AppButtonVariant.secondary
                : AppButtonVariant.text,
            onPressed: () => onView(value),
          ),
        ),
    ],
  );
}
