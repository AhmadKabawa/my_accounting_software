import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import '../domain/pos_keys.dart';
import 'localization/pos_counter_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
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

    final gap = context.ui.spacing.xs;
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++) ...[
                  _TabChip(
                    key: ValueKey(tabs[i].uuid),
                    label:
                        '${tabs[i].customerName ?? '$cartLabel ${i + 1}'}${tabs[i].lines.isEmpty ? '' : ' (${tabs[i].lines.length})'}',
                    selected: i == active,
                    showClose: tabs.length > 1,
                    enabled: canSwitch,
                    onSelect: () => onTabSwitched(i),
                    onClose: () => _confirmClose(
                      context,
                      i,
                      tabs[i].lines.isNotEmpty || tabs[i].customerId != null,
                    ),
                  ),
                  SizedBox(width: gap),
                ],
              ],
            ),
          ),
        ),
        SizedBox(width: gap),
        AppIconButton(
          AppIcons.add,
          key: const ValueKey('pos.addBasket'),
          tooltipKey: PosKeys.newSale,
          onPressed: canSwitch ? onTabAdded : null,
          size: AppButtonSize.small,
          variant: AppButtonVariant.outlined,
        ),
      ],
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

class _TabChip extends StatefulWidget {
  const _TabChip({
    super.key,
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
  State<_TabChip> createState() => _TabChipState();
}

class _TabChipState extends State<_TabChip> {
  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.selected)
        Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.selected) _reveal();
  }

  @override
  void didUpdateWidget(_TabChip old) {
    super.didUpdateWidget(old);
    if (widget.selected && !old.selected) _reveal();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = widget.selected;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.enabled ? widget.onSelect : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: AppComponentSize.posRow.of(context),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: context.ui.spacing.md,
                    end: context.ui.spacing.sm,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: AppComponentSize.fieldSmallWidth.of(context),
                    ),
                    child: AppText.raw(
                      widget.label,
                      type: AppTextType.titleSmall,
                      color: selected
                          ? colors.onPrimaryContainer
                          : colors.onSurface,
                      maxLines: 1,
                      useEllipsis: true,
                    ),
                  ),
                ),
                if (selected && widget.showClose)
                  AppIconButton(
                    AppIcons.close,
                    tooltipKey: PosCounterKeys.closeTab,
                    onPressed: widget.enabled ? widget.onClose : null,
                    size: AppButtonSize.small,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
