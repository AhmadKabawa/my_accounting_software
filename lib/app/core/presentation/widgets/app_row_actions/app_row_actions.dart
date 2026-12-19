import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';

/// One record action: icon + accessible name (shown as tooltip / menu label).
class AppRowAction {
  const AppRowAction({
    required this.icon,
    required this.labelKey,
    required this.onPressed,
    this.destructive = false,
    this.iconColor,
    this.disabledReasonKey,
    this.disabledReasonArgs,
  });

  final AppIconData icon;
  final AppKey labelKey;
  final VoidCallback? onPressed;

  /// Drawn with the danger style (e.g. delete).
  final bool destructive;

  /// Optional tint for the icon only; leaves the button surface unchanged.
  final Color? iconColor;

  /// Optional localized explanation for a disabled action.
  final AppKey? disabledReasonKey;
  final Map<String, String>? disabledReasonArgs;
}

/// Row/card actions as icon buttons (never text buttons).
///
/// At most [maxVisible] actions are shown inline as icon buttons with
/// tooltips: the first [maxVisible] of [primary]. Any further [primary]
/// actions join [overflow] in the "more" menu (icon + label), so a row never
/// shows more than two icons plus the menu.
class AppRowActions extends StatelessWidget {
  const AppRowActions({
    super.key,
    this.primary = const [],
    this.overflow = const [],
    this.singleOrMenu = false,
  });

  static const maxVisible = 2;

  final List<AppRowAction> primary;
  final List<AppRowAction> overflow;

  /// Sales-units rows use one icon for a single action and one menu for 2+.
  /// Other CRUD surfaces retain the default two-inline-actions behavior.
  final bool singleOrMenu;

  @override
  Widget build(BuildContext context) {
    final all = [...primary, ...overflow];
    if (singleOrMenu) {
      if (all.isEmpty) return const SizedBox.shrink();
      if (all.length == 1) return _row([all.single], const []);
      return _row(const [], all);
    }
    final inline = primary.take(maxVisible).toList();
    final menu = [...primary.skip(maxVisible), ...overflow];
    return _row(inline, menu);
  }

  Widget _row(List<AppRowAction> primary, List<AppRowAction> overflow) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final action in primary)
        AppIconButton(
          action.icon,
          tooltipKey: action.labelKey,
          variant: action.destructive
              ? AppButtonVariant.danger
              : AppButtonVariant.text,
          size: AppButtonSize.small,
          color: action.iconColor,
          disabledReasonKey: action.disabledReasonKey,
          disabledReasonArgs: action.disabledReasonArgs,
          onPressed: action.onPressed,
        ),
      if (overflow.isNotEmpty)
        AppMenu(
          tooltipKey: CatalogUiKeys.moreActions,
          icon: AppIcons.more,
          entries: [
            for (final action in overflow)
              AppMenuEntry(
                label: action.labelKey,
                icon: action.icon,
                enabled: action.onPressed != null,
                description: action.onPressed == null
                    ? action.disabledReasonKey
                    : null,
                descriptionArgs: action.onPressed == null
                    ? action.disabledReasonArgs
                    : null,
                onSelected: action.onPressed ?? () {},
              ),
          ],
        ),
    ],
  );
}
