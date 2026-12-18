import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import 'sales_units_actions.dart';
import 'sales_units_keys.dart';
import 'sales_units_panel_keys.dart';
import 'sales_units_selection_scope.dart';
import 'sales_units_view_controller.dart';
import 'sales_units_task_catalog.dart';
import 'sales_units_text_styles.dart';
import 'sales_units_query.dart';

part 'sales_units_selection_bar.part.dart';
part 'sales_units_panel_form.part.dart';

enum SalesUnitsPanelMode { tasks, add }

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
    this.pinsExecution = false,
  });

  final SalesUnitsAction action;
  final AppKey labelKey;
  final bool pinsExecution;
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
    this.tab,
    this.header,
  });

  final SalesUnitsViewController controller;
  final List<SalesUnitsPanelItem> items;
  final List<SalesUnitsPanelTask> tasks;
  final SalesUnitsAction? initialAction;
  final SalesUnitsTab? tab;
  final Widget? header;

  @override
  State<SalesUnitsControlPanel> createState() => _SalesUnitsControlPanelState();
}

class _SalesUnitsControlPanelState extends State<SalesUnitsControlPanel> {
  SalesUnitsAction? _action;
  late Map<String, SalesUnitsPanelItem> _items;

  @override
  void initState() {
    super.initState();
    _action = widget.initialAction;
    _indexItems();
  }

  @override
  void didUpdateWidget(covariant SalesUnitsControlPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialAction != oldWidget.initialAction ||
        widget.tab != oldWidget.tab) {
      _action = widget.initialAction;
    }
    if (!identical(widget.items, oldWidget.items)) _indexItems();
  }

  void _indexItems() {
    _items = {for (final item in widget.items) item.row.key.value: item};
  }

  Set<String> get _selected => widget.controller.state.selectedRowKeys;

  void _toggleGroup(bool Function(SalesUnitsPanelItem) inGroup) {
    final keys = {for (final item in widget.items.where(inGroup)) item.row.key};
    widget.controller.setSelectedRowKeys(
      toggleSalesUnitsGroup(
        _selected,
        widget.items.map((item) => item.row),
        (row) => keys.contains(row.key),
      ),
    );
  }

  Widget _shortcut(String label, bool Function(SalesUnitsPanelItem) inGroup) =>
      AppButton.raw(
        label,
        variant: AppButtonVariant.outlined,
        size: AppButtonSize.small,
        onPressed: () => _toggleGroup(inGroup),
      );

  Widget _selection(BuildContext context) {
    final gap = context.ui.spacing.sm;
    final colors = widget.items.map((item) => item.color).nonNulls.toSet();
    final sizes = widget.items.map((item) => item.size).nonNulls.toSet();
    final selected = _selected.where(_items.containsKey).toSet();
    final shortcuts = [
      _shortcut(SalesUnitsKeys.panelAll.tr(context: context), (_) => true),
      for (final color in colors)
        _shortcut(color, (item) => item.color == color),
      for (final size in sizes) _shortcut(size, (item) => item.size == size),
      _shortcut(
        SalesUnitsPanelKeys.shortcutVisible.tr(context: context),
        (item) => item.isVisible,
      ),
      _shortcut(
        SalesUnitsPanelKeys.shortcutMissing.tr(context: context),
        (item) => item.isMissing,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        const AppText(
          SalesUnitsKeys.panelSelected,
          type: SalesUnitsTextStyles.sectionTitle,
        ),
        if (selected.isNotEmpty)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  2 * context.ui.size.height(AppComponentSize.chipHeight) + gap,
            ),
            child: SingleChildScrollView(
              primary: false,
              child: AppChipSelect<String>(
                small: true,
                options: [
                  for (final key in selected)
                    AppChipOption(value: key, label: _items[key]!.label),
                ],
                selected: selected,
                onChanged: (next) => widget.controller.setSelectedRowKeys({
                  ..._selected.difference(selected),
                  ...next,
                }),
              ),
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final shortcut in shortcuts)
                SizedBox(
                  width: (constraints.maxWidth - gap) / 2,
                  child: shortcut,
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final taskByAction = {for (final task in widget.tasks) task.action: task};
      final tab = widget.tab;
      final options = tab == null
          ? [
              for (final task in widget.tasks)
                (action: task.action, label: task.labelKey),
            ]
          : SalesUnitsTaskCatalog.tasksFor(
              tab,
            ).where((task) => taskByAction.containsKey(task.action)).toList();
      final option =
          options.where((item) => item.action == _action).firstOrNull ??
          options.firstOrNull;
      if (option == null) return const SizedBox.shrink();
      final task = taskByAction[option.action]!;
      final plan = task.action.plan([
        for (final key in _selected)
          if (_items[key] case final item?) item.row,
      ]);
      final menu = Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppMenu(
          labelKey: option.label,
          tooltipKey: SalesUnitsKeys.panelTask,
          icon: AppIcons.expand,
          entries: [
            for (final item in options)
              AppMenuEntry(
                label: item.label,
                onSelected: () {
                  widget.controller.panelAction = item.action;
                  setState(() => _action = item.action);
                },
              ),
          ],
        ),
      );
      final leading = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          _selection(context),
          if (widget.header case final header?) header,
          AppText.raw(
            SalesUnitsPanelKeys.impactCount.tr(
              context: context,
              namedArgs: {'count': plan.targets.length.toString()},
            ),
            type: SalesUnitsTextStyles.description,
          ),
          if (plan.excludedCount > 0)
            AppText.raw(
              SalesUnitsPanelKeys.excludedCount.tr(
                context: context,
                namedArgs: {'count': plan.excludedCount.toString()},
              ),
              type: SalesUnitsTextStyles.description,
            ),
          if (plan.block == SalesUnitsActionBlock.noTargets)
            const AppText(
              SalesUnitsKeys.panelNoTargets,
              type: SalesUnitsTextStyles.description,
            ),
          if (plan.block == SalesUnitsActionBlock.multipleTargets)
            const AppText(
              SalesUnitsPanelKeys.singleTargetRequired,
              type: SalesUnitsTextStyles.description,
            ),
        ],
      );
      final body = KeyedSubtree(
        key: ValueKey(task.action),
        child: task.body(plan),
      );
      return LayoutBuilder(
        builder: (context, constraints) {
          final bounded = constraints.hasBoundedHeight;
          final content = task.pinsExecution
              ? _SalesUnitsFormScope(leading: leading, child: body)
              : SalesUnitsPanelForm(children: [leading, body]);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              menu,
              if (bounded) Flexible(child: content) else content,
            ],
          );
        },
      );
    },
  );
}
