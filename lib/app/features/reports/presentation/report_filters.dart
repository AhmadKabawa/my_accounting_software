import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_row.dart';
import 'package:accounting_software/app/features/reports/presentation/localization/report_keys.dart';
import 'package:accounting_software/app/features/reports/presentation/reports_cubit.dart';

typedef ReportFilterSlot = CrudSlotContext<ReportRow, ReportQuery, ReportsCubit>;

List<Widget> reportFilters(ReportFilterSlot slot) {
  final query = slot.state.query;
  final snapshot = slot.cubit.scope.snapshot;
  return [
    if (!query.isValuation)
      AppDateRangeField(
        label: ReportKeys.period,
        value: DateTimeRange(start: query.from, end: query.through),
        onChanged: (range) {
          if (range == null) {
            final initial = slot.cubit.initialQuery;
            slot.cubit.setQuery(query.copyWith(from: initial.from, through: initial.through, page: 1));
          } else {
            slot.cubit.setQuery(query.copyWith(
              from: DateTime.utc(range.start.year, range.start.month, range.start.day),
              through: DateTime.utc(range.end.year, range.end.month, range.end.day),
              page: 1,
            ));
          }
        },
      ),
    CoreEntityPickerField<int>.fromSource(
      label: ReportKeys.branch.tr(context: slot.context),
      selected: query.branchId == null ? const [] : [query.branchId!],
      source: EntityPickerSource<int>(
        options: [
          for (final branch in snapshot.viewableBranches)
            AppEntityOption(value: branch.id, label: branch.name, code: branch.code),
        ],
        canRead: true,
      ),
      onChanged: (values) => slot.cubit.setQuery(query.copyWith(
        page: 1, branchId: values.isEmpty ? null : values.single,
        clearBranch: values.isEmpty, clearWarehouse: true,
      )),
    ),
    if (query.isValuation)
      CoreEntityPickerField<int>.fromSource(
        label: ReportKeys.warehouse.tr(context: slot.context),
        selected: query.warehouseId == null ? const [] : [query.warehouseId!],
        source: EntityPickerSource<int>(
          options: [
            for (final warehouse in snapshot.warehouses)
              if (query.branchId == null || warehouse.branchId == query.branchId)
                AppEntityOption(value: warehouse.id, label: warehouse.name, code: warehouse.code),
          ],
          canRead: true,
        ),
        onChanged: (values) => slot.cubit.setQuery(query.copyWith(
          page: 1, warehouseId: values.isEmpty ? null : values.single,
          clearWarehouse: values.isEmpty,
        )),
      )
    else
      _CashierFilter(value: query.cashier, onApply: (value) => slot.cubit.setQuery(
        query.copyWith(page: 1, cashier: value.trim()),
      )),
  ];
}

List<FilterBarFilter> reportFilterChips(ReportFilterSlot slot) {
  final query = slot.state.query;
  final snapshot = slot.cubit.scope.snapshot;
  return [
    if (query.branchId != null)
      FilterBarFilter(
        id: 'branch', label: ReportKeys.branch,
        value: snapshot.viewableBranches.firstWhere((b) => b.id == query.branchId).name,
        onRemove: () => slot.cubit.setQuery(query.copyWith(page: 1, clearBranch: true, clearWarehouse: true)),
      ),
    if (query.warehouseId != null && query.isValuation)
      FilterBarFilter(
        id: 'warehouse', label: ReportKeys.warehouse,
        value: snapshot.warehouses.firstWhere((w) => w.id == query.warehouseId).name,
        onRemove: () => slot.cubit.setQuery(query.copyWith(page: 1, clearWarehouse: true)),
      ),
    if (!query.isValuation && query.cashier.isNotEmpty)
      FilterBarFilter(id: 'cashier', label: ReportKeys.cashier,
        value: query.cashier,
        onRemove: () => slot.cubit.setQuery(query.copyWith(page: 1, cashier: '')),
      ),
  ];
}

class _CashierFilter extends StatefulWidget {
  const _CashierFilter({required this.value, required this.onApply});
  final String value;
  final ValueChanged<String> onApply;
  @override
  State<_CashierFilter> createState() => _CashierFilterState();
}

class _CashierFilterState extends State<_CashierFilter> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);
  @override
  void didUpdateWidget(covariant _CashierFilter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  void _apply() => widget.onApply(_controller.text);
  @override
  Widget build(BuildContext context) => AppTextField(
    controller: _controller, labelKey: ReportKeys.cashierFilter,
    textInputAction: TextInputAction.search, onSubmitted: _apply,
    suffix: AppIconButton(AppIcons.search, tooltipKey: ReportKeys.apply, onPressed: _apply),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
