import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/task_step_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/scope_picker.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/scope_lookup_field.dart';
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
part 'sales_units_scope_selection.part.dart';

enum SalesUnitsPanelMode { tasks, add }

class SalesUnitsPanelItem {
  const SalesUnitsPanelItem({
    required this.row,
    required this.label,
    this.color,
    this.size,
    this.swatchHex,
    this.isVisible = true,
    this.isMissing = false,
  });

  final SalesUnitsSelectionRow row;
  final String label;
  final String? color;
  final String? size;
  final String? swatchHex;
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
          const TaskStepHeader(WorkPanelKeys.stepScope),
          _SalesUnitsScopeSelection(
            controller: widget.controller,
            items: widget.items,
          ),
          if (widget.header case final header?) header,
          ScopeSummary(
            total: widget.items.length,
            selectedLabels: [
              for (final row in plan.targets) _items[row.key.value]!.label,
            ],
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
              : SalesUnitsPanelForm(
                  children: [
                    leading,
                    const TaskStepHeader(WorkPanelKeys.stepValue),
                    body,
                  ],
                );
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              menu,
              // Same contract as WorkPanelShell: only drafts carry a badge.
              if (tab == SalesUnitsTab.variants &&
                  task.action != SalesUnitsAction.labels)
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: WorkPanelSaveBadge(mode: WorkPanelSaveMode.draft),
                ),
              if (bounded) Flexible(child: content) else content,
            ],
          );
        },
      );
    },
  );
}
