import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/matrix_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_models.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Header of one row or column: its label (or the caller's own widget) and a
/// menu with fill / select / disable / enable for that whole line.
class MatrixAxisHeader extends StatelessWidget {
  const MatrixAxisHeader({
    super.key,
    required this.item,
    required this.isRow,
    required this.controller,
    required this.onFill,
    this.builder,
    this.showMenu = true,
  });

  final MatrixAxisItem item;
  final bool isRow;
  final MatrixController controller;

  /// Opens the apply panel scoped to this line.
  final ValueChanged<MatrixScope> onFill;
  final Widget Function(BuildContext context, MatrixAxisItem item)? builder;
  final bool showMenu;

  MatrixScope get _scope =>
      isRow ? MatrixScope.row(item.id) : MatrixScope.column(item.id);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child:
              builder?.call(context, item) ??
              AppText.raw(
                item.label,
                type: AppTextType.labelLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
        ),
        if (showMenu)
          AppDropdownMenu(
            anchorBuilder: (context, toggle, open) => AppIconButton(
              AppIcons.more,
              tooltipKey: MatrixKeys.menuMore,
              size: AppButtonSize.small,
              onPressed: toggle,
            ),
            children: [
              AppDropdownItem(
                label: isRow
                    ? MatrixKeys.menuFillRow
                    : MatrixKeys.menuFillColumn,
                icon: AppIcons.edit,
                onPressed: () => onFill(_scope),
              ),
              AppDropdownItem(
                label: isRow
                    ? MatrixKeys.menuSelectRow
                    : MatrixKeys.menuSelectColumn,
                icon: AppIcons.checklist,
                onPressed: () => controller.selectScope(_scope),
              ),
              AppDropdownItem(
                label: MatrixKeys.menuDisable,
                icon: AppIcons.close,
                onPressed: () => controller.setDisabled(
                  controller.keysFor(_scope),
                  disabled: true,
                ),
              ),
              AppDropdownItem(
                label: MatrixKeys.menuEnable,
                icon: AppIcons.check,
                onPressed: () => controller.setDisabled(
                  controller.keysFor(_scope, includeDisabled: true),
                  disabled: false,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
