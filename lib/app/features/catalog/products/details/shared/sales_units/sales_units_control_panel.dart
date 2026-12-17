import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import 'sales_units_actions.dart';
import 'sales_units_keys.dart';
import 'sales_units_panel_keys.dart';
import 'sales_units_row_key.dart';
import 'sales_units_selection_scope.dart';
import 'sales_units_view_controller.dart';

class SalesUnitsPanelItem {
  const SalesUnitsPanelItem({
    required this.row,
    required this.label,
    this.color,
    this.size,
    this.isVisible = true,
    this.isMissing = false,
  });

  final SalesUnitsSelectionRow row;
  final String label;
  final String? color;
  final String? size;
  final bool isVisible;
  final bool isMissing;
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
    this.initialAction,
    this.header,
  });

  final SalesUnitsViewController controller;
  final List<SalesUnitsPanelItem> items;
  final List<SalesUnitsPanelTask> tasks;
  final SalesUnitsAction? initialAction;
  final Widget? header;

  @override
  State<SalesUnitsControlPanel> createState() => _SalesUnitsControlPanelState();
}

class _SalesUnitsControlPanelState extends State<SalesUnitsControlPanel> {
  static const int _maxVisibleSelectedChips = 6;
  late SalesUnitsAction _action =
      widget.tasks.any((task) => task.action == widget.initialAction)
          ? widget.initialAction!
          : widget.tasks.first.action;

  Set<String> get _selected => widget.controller.state.selectedRowKeys;

  SalesUnitsSelectionRow? _rowForKey(String key) {
    final item = widget.items
        .where((candidate) => candidate.row.key.value == key)
        .firstOrNull;
    if (item != null) return item.row;
    final parsed = SalesUnitsRowKey.tryParse(key);
    return parsed == null ? null : SalesUnitsSelectionRow(key: parsed);
  }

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
      final rows = <SalesUnitsSelectionRow>[
        for (final key in _selected)
          if (_rowForKey(key) case final row?) row,
      ];
      final plan = _action.plan(rows);
      final colors = widget.items.map((item) => item.color).nonNulls.toSet();
      final sizes = widget.items.map((item) => item.size).nonNulls.toSet();
      final visibleKeys = _selected.take(_maxVisibleSelectedChips).toSet();
      final hiddenKeys = _selected.difference(visibleKeys);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          const AppText(SalesUnitsKeys.panelSelected),
          AppChipSelect<String>(
            options: [
              for (final item in widget.items)
                if (visibleKeys.contains(item.row.key.value))
                  AppChipOption(value: item.row.key.value, label: item.label),
            ],
            selected: visibleKeys,
            onChanged: (next) {
              widget.controller.setSelectedRowKeys({...hiddenKeys, ...next});
            },
          ),
          if (_selected.length > _maxVisibleSelectedChips)
            AppText.raw(
              '+${_selected.length - _maxVisibleSelectedChips}',
              color: context.ui.theme.colors.onSurfaceVariant,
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
              _shortcut(
                SalesUnitsPanelKeys.shortcutVisible.tr(context: context),
                (item) => item.isVisible,
              ),
              _shortcut(
                SalesUnitsPanelKeys.shortcutMissing.tr(context: context),
                (item) => item.isMissing,
              ),
            ],
          ),
          if (widget.header != null) widget.header!,
          const AppText(SalesUnitsKeys.panelTask),
          AppDropdownMenu(
            anchorBuilder: (menuContext, toggle, open) => AppButton.raw(
              task.labelKey.tr(context: menuContext),
              variant: AppButtonVariant.outlined,
              size: AppButtonSize.small,
              onPressed: toggle,
            ),
            children: [
              for (final option in widget.tasks)
                AppDropdownItem(
                  label: option.labelKey,
                  selected: option.action == _action,
                  onPressed: () => setState(() => _action = option.action),
                ),
            ],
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
          if (plan.block == SalesUnitsActionBlock.multipleTargets)
            const AppText(SalesUnitsPanelKeys.singleTargetRequired),
          KeyedSubtree(key: ValueKey(_action), child: task.body(plan)),
        ],
      );
    },
  );
}


/// Responsive entry point for selected-row actions. The owning screen keeps
/// the selection; closing the panel never clears it.
class SalesUnitsSelectionBar extends StatefulWidget {
  const SalesUnitsSelectionBar({
    super.key,
    required this.controller,
    required this.onOpen,
  });

  final SalesUnitsViewController controller;
  final ValueChanged<SalesUnitsAction?> onOpen;

  @override
  State<SalesUnitsSelectionBar> createState() => _SalesUnitsSelectionBarState();
}

class _SalesUnitsSelectionBarState extends State<SalesUnitsSelectionBar> {
  late int _previousCount = widget.controller.state.selectedRowKeys.length;
  bool _desktopOpenScheduled = false;
  bool _desktopOpenedForSelection = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSelectionChanged);
  }

  @override
  void didUpdateWidget(covariant SalesUnitsSelectionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onSelectionChanged);
      _previousCount = widget.controller.state.selectedRowKeys.length;
      widget.controller.addListener(_onSelectionChanged);
    }
  }

  void _onSelectionChanged() {
    final count = widget.controller.state.selectedRowKeys.length;
    final shouldOpenDesktop = _previousCount == 0 && count > 0;
    if (count == 0) _desktopOpenedForSelection = false;
    _previousCount = count;
    if (mounted) setState(() {});
    if (shouldOpenDesktop) _scheduleDesktopOpen();
  }

  void _scheduleDesktopOpen() {
    if (_desktopOpenScheduled || !mounted) return;
    _desktopOpenScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _desktopOpenScheduled = false;
      if (!mounted || widget.controller.state.selectedRowKeys.isEmpty) return;
      if (context.ui.screen.isDesktop) {
        _desktopOpenedForSelection = true;
        widget.onOpen(null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.controller.state.selectedRowKeys.length;
    if (count > 0 &&
        !_desktopOpenedForSelection &&
        context.ui.screen.isDesktop) {
      _scheduleDesktopOpen();
    }
    if (count == 0 || context.ui.screen.isDesktop) {
      return const SizedBox.shrink();
    }
    return Row(
      children: [
        Expanded(
          child: AppText.raw(
            SalesUnitsPanelKeys.selectedCount.tr(context: context, namedArgs: {'count': count.toString()}),
          ),
        ),
        AppButton(
          SalesUnitsPanelKeys.selectionActions,
          size: AppButtonSize.small,
          onPressed: () => widget.onOpen(null),
        ),
      ],
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSelectionChanged);
    super.dispose();
  }
}
