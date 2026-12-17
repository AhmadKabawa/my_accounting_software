import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import 'sales_units_actions.dart';
import 'sales_units_keys.dart';
import 'sales_units_row_key.dart';
import 'sales_units_selection_scope.dart';
import 'sales_units_view_controller.dart';

class SalesUnitsPanelItem {
  const SalesUnitsPanelItem({
    required this.row,
    required this.label,
    this.color,
    this.size,
  });

  final SalesUnitsSelectionRow row;
  final String label;
  final String? color;
  final String? size;
}

/// One task of the panel: its rules come from [action], its inputs from [body].
class SalesUnitsPanelTask {
  const SalesUnitsPanelTask({
    required this.action,
    required this.labelKey,
    required this.body,
  });

  final SalesUnitsAction action;
  final AppKey labelKey;
  final Widget Function(SalesUnitsActionPlan plan) body;
}

/// Selection lives in [controller], so changing the task never loses it.
class SalesUnitsControlPanel extends StatefulWidget {
  const SalesUnitsControlPanel({
    super.key,
    required this.controller,
    required this.items,
    required this.tasks,
  });

  final SalesUnitsViewController controller;
  final List<SalesUnitsPanelItem> items;
  final List<SalesUnitsPanelTask> tasks;

  @override
  State<SalesUnitsControlPanel> createState() => _SalesUnitsControlPanelState();
}

class _SalesUnitsControlPanelState extends State<SalesUnitsControlPanel> {
  late SalesUnitsAction _action = widget.tasks.first.action;

  Set<String> get _selected => widget.controller.state.selectedRowKeys;

  Widget _shortcut(String label, bool Function(SalesUnitsPanelItem) inGroup) =>
      AppButton.raw(
        label,
        variant: AppButtonVariant.outlined,
        size: AppButtonSize.small,
        onPressed: () {
          final keys = {
            for (final item in widget.items.where(inGroup)) item.row.key,
          };
          widget.controller.setSelectedRowKeys(
            toggleSalesUnitsGroup(
              _selected,
              widget.items.map((item) => item.row),
              (row) => keys.contains(row.key),
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final gap = context.ui.spacing.sm;
      final task = widget.tasks.firstWhere((task) => task.action == _action);
      final rows = [
        for (final key in _selected)
          widget.items.where((item) => item.row.key.value == key).firstOrNull
                  ?.row ??
              SalesUnitsSelectionRow(key: SalesUnitsRowKey.tryParse(key)!),
      ];
      final plan = _action.plan(rows);
      final colors = widget.items.map((item) => item.color).nonNulls.toSet();
      final sizes = widget.items.map((item) => item.size).nonNulls.toSet();
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          const AppText(SalesUnitsKeys.panelTask),
          AppChipSelect<SalesUnitsAction>(
            multiple: false,
            options: [
              for (final task in widget.tasks)
                AppChipOption(
                  value: task.action,
                  label: task.labelKey.tr(context: context),
                ),
            ],
            selected: {_action},
            onChanged: (next) {
              if (next.isNotEmpty) setState(() => _action = next.first);
            },
          ),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              _shortcut(SalesUnitsKeys.panelAll.tr(context: context), (_) => true),
              for (final color in colors)
                _shortcut(color, (item) => item.color == color),
              for (final size in sizes)
                _shortcut(size, (item) => item.size == size),
            ],
          ),
          const AppText(SalesUnitsKeys.panelSelected),
          AppChipSelect<String>(
            options: [
              for (final item in widget.items)
                if (_selected.contains(item.row.key.value))
                  AppChipOption(value: item.row.key.value, label: item.label),
            ],
            selected: _selected,
            onChanged: widget.controller.setSelectedRowKeys,
          ),
          AppText.raw(
            '${SalesUnitsKeys.panelImpact.tr(context: context)}: ${plan.targets.length}',
          ),
          if (plan.excludedCount > 0)
            AppText.raw(
              '${SalesUnitsKeys.panelExcluded.tr(context: context)}: '
              '${plan.excludedCount}',
            ),
          if (plan.block == SalesUnitsActionBlock.noTargets)
            const AppText(SalesUnitsKeys.panelNoTargets),
          if (plan.block == SalesUnitsActionBlock.mixedColors)
            const AppText(SalesUnitsKeys.panelMixedColors),
          KeyedSubtree(key: ValueKey(_action), child: task.body(plan)),
        ],
      );
    },
  );
}
