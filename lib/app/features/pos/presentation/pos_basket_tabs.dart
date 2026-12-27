import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import '../domain/pos_keys.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

/// Compact horizontal strip allowing the cashier to keep multiple open baskets.
class PosBasketTabs extends StatelessWidget {
  const PosBasketTabs({
    super.key,
    required this.controller,
    required this.onTabSwitched,
    required this.onTabAdded,
    required this.onTabClosed,
  });

  final PosController controller;
  final ValueChanged<int> onTabSwitched;
  final VoidCallback onTabAdded;
  final ValueChanged<int> onTabClosed;

  @override
  Widget build(BuildContext context) {
    final tabs = controller.basketTabs.isEmpty && controller.basket != null
        ? [controller.basket!]
        : controller.basketTabs;
    final active = controller.activeBasketTab.clamp(
      0,
      tabs.isEmpty ? 0 : tabs.length - 1,
    );
    final cartLabel = PosKeys.cart.tr(context: context);
    final canSwitch = !controller.busy && controller.basket?.pending == null;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            if (i > 0) SizedBox(width: context.ui.spacing.xs),
            _TabChip(
              label: tabs[i].lines.isEmpty
                  ? '$cartLabel ${i + 1}'
                  : '$cartLabel ${i + 1} (${tabs[i].lines.length})',
              selected: i == active,
              showClose: tabs.length > 1,
              enabled: canSwitch,
              onSelect: () => onTabSwitched(i),
              onClose: () =>
                  _confirmClose(context, i, tabs[i].lines.isNotEmpty),
            ),
          ],
          SizedBox(width: context.ui.spacing.xs),
          AppIconButton(
            AppIcons.add,
            tooltipKey: PosKeys.newSale,
            onPressed: canSwitch ? onTabAdded : null,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClose(
    BuildContext context,
    int index,
    bool hasLines,
  ) async {
    if (!hasLines || await posConfirm(context, PosKeys.clearConfirm)) {
      onTabClosed(index);
    }
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.showClose,
    required this.enabled,
    required this.onSelect,
    required this.onClose,
  });

  final String label;
  final bool selected;
  final bool showClose;
  final bool enabled;
  final VoidCallback onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton.raw(
          label,
          onPressed: enabled ? onSelect : null,
          size: AppButtonSize.small,
          variant: selected
              ? AppButtonVariant.primary
              : AppButtonVariant.outlined,
        ),
        if (showClose && selected)
          AppIconButton(
            AppIcons.close,
            tooltipKey: PosKeys.delete,
            onPressed: enabled ? onClose : null,
            size: AppButtonSize.small,
            variant: AppButtonVariant.text,
          ),
      ],
    );
  }
}
