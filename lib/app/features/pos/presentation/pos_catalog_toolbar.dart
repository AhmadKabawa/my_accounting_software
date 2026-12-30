import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import '../domain/pos_keys.dart';
import 'localization/pos_workspace_keys.dart';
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
  Widget build(BuildContext context) => Wrap(
    spacing: context.ui.spacing.xs,
    runSpacing: context.ui.spacing.xs,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      AppButton(
        PosKeys.favorites,
        size: AppButtonSize.small,
        density: AppDensity.compact,
        icon: favoritesOnly ? AppIcons.star : AppIcons.starOutline,
        onPressed: onFavorites,
        variant: favoritesOnly
            ? AppButtonVariant.secondary
            : AppButtonVariant.outlined,
      ),
      AppButton(
        PosKeys.available,
        size: AppButtonSize.small,
        density: AppDensity.compact,
        onPressed: onAvailable,
        variant: available
            ? AppButtonVariant.secondary
            : AppButtonVariant.outlined,
      ),
      AppDropdownMenu(
        anchorBuilder: (context, toggle, open) => AppButton(
          prefs.bestSelling ? PosKeys.bestSelling : PosWorkspaceKeys.sortName,
          icon: AppIcons.expand,
          size: AppButtonSize.small,
          density: AppDensity.compact,
          onPressed: toggle,
          variant: AppButtonVariant.text,
        ),
        children: [
          for (final best in [false, true])
            AppDropdownItem(
              label: best ? PosKeys.bestSelling : PosWorkspaceKeys.sortName,
              selected: prefs.bestSelling == best,
              onPressed: () {
                if (prefs.bestSelling != best) onSort();
              },
            ),
        ],
      ),
    ],
  );

  Widget viewSwitcher(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: AppSurfaceShape.control.circular(context),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final view in [PosCatalogView.images, PosCatalogView.list])
          Semantics(
            selected: prefs.view == view,
            child: AppIconButton(
              view == PosCatalogView.images
                  ? AppIcons.gridView
                  : AppIcons.tableView,
              key: ValueKey('pos.view.${view.name}'),
              tooltipKey: view == PosCatalogView.images
                  ? PosWorkspaceKeys.cards
                  : PosWorkspaceKeys.strips,
              size: AppButtonSize.small,
              density: AppDensity.compact,
              variant: prefs.view == view
                  ? AppButtonVariant.primary
                  : AppButtonVariant.text,
              onPressed: () => onView(view),
            ),
          ),
      ],
    ),
  );
}
