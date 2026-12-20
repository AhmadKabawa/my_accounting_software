import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/widgets/cashbox_reference_picker.dart';

CrudSortConfig<CashboxQuery, C> cashboxSort<T, C extends CashboxPagedCubit<T>>(
  AppKey name,
  AppKey code,
) => CrudSortConfig<CashboxQuery, C>(
  options: [
    FilterBarSortOption(key: CashboxSort.name.name, label: name),
    FilterBarSortOption(key: CashboxSort.branch.name, label: CashboxKeys.branch),
  ],
  current: (query) => [
    for (final sort in query.sort.criteria)
      FilterBarSort(sort.field.name, sort.ascending),
  ],
  tableKey: (query) => query.sort.criteria.first.field.name,
  tableAscending: (query) => query.sort.criteria.first.ascending,
  apply: (cubit, sorts) {
    if (sorts.isEmpty) return;
    cubit.setQuery(cubit.state.query.copyWith(
      page: 1,
      sort: SortCriteria.of([
        for (final sort in sorts)
          SortCriterion(
            CashboxSort.values.byName(sort.key),
            sort.ascending
                ? SortDirection.ascending
                : SortDirection.descending,
          ),
      ]),
    ));
  },
  applyTable: (cubit, sort) => cubit.setQuery(cubit.state.query.copyWith(
    page: 1,
    sort: SortCriteria.single(
      CashboxSort.values.byName(sort.key),
      direction: sort.ascending
          ? SortDirection.ascending
          : SortDirection.descending,
    ),
  )),
);

typedef CashboxListSlot = CrudSlotContext<
  Cashbox, CashboxQuery, CashboxesListCubit
>;

List<Widget> cashboxFilters(CashboxListSlot slot) {
  final branches = slot.cubit.access.access.state.snapshot?.viewableBranches ??
      const [];
  final query = slot.state.query;
  return [
    CoreEntityPickerField<int>.fromSource(
      label: CashboxKeys.branch.tr(context: slot.context),
      fieldWidth: AppFieldWidth.small,
      selected: query.branchId == null ? const [] : [query.branchId!],
      source: EntityPickerSource<int>(
        canRead: slot.cubit.access.canRead,
        options: [
          for (final branch in branches)
            AppEntityOption(
              value: branch.id, label: branch.name, code: branch.code,
            ),
        ],
      ),
      onChanged: (ids) => slot.cubit.setQuery(query.copyWith(
        page: 1,
        branchId: ids.isEmpty ? null : ids.single,
        clearBranch: ids.isEmpty,
      )),
    ),
    CashboxReferencePicker(
      repository: slot.cubit.repository,
      access: slot.cubit.access,
      kind: CashboxReferenceKind.currency,
      selected: query.currencyId == null ? null : CashboxReference(
        id: query.currencyId!, name: query.currencyId.toString(),
      ),
      enabled: slot.cubit.access.canRead,
      readOnlyScope: true,
      onChanged: (value) => slot.cubit.setQuery(query.copyWith(
        page: 1, currencyId: value?.id, clearCurrency: value == null,
      )),
    ),
  ];
}

List<FilterBarFilter> cashboxActiveFilters<T, C extends CashboxPagedCubit<T>>(
  CrudSlotContext<T, CashboxQuery, C> slot,
) => [
  if (slot.state.query.branchId != null)
    FilterBarFilter(
      id: 'branch',
      label: CashboxKeys.branch,
      value: _cashboxBranchName(slot),
      onRemove: () => slot.cubit.setQuery(
        slot.state.query.copyWith(page: 1, clearBranch: true),
      ),
    ),
  if (slot.state.query.currencyId != null)
    FilterBarFilter(
      id: 'currency',
      label: CashboxKeys.currency,
      value: slot.state.query.currencyId.toString(),
      onRemove: () => slot.cubit.setQuery(
        slot.state.query.copyWith(page: 1, clearCurrency: true),
      ),
    ),
  if (slot.state.query.active != null)
    FilterBarFilter(
      id: 'active',
      label: CashboxKeys.status,
      value: (slot.state.query.active! ? CashboxKeys.active : CashboxKeys.inactive)
          .tr(context: slot.context),
      onRemove: () => slot.cubit.setQuery(
        slot.state.query.copyWith(page: 1, clearActive: true),
      ),
    ),
];

Widget cashboxText(String? value) => value == null || value.isEmpty
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(value);

Widget cashboxStatus(bool active) => AppBadge(
  label: active ? CashboxKeys.active : CashboxKeys.inactive,
  tone: active ? AppBadgeTone.success : AppBadgeTone.neutral,
);



String _cashboxBranchName<T, C extends CashboxPagedCubit<T>>(
  CrudSlotContext<T, CashboxQuery, C> slot,
) {
  for (final branch in slot.cubit.access.access.state.snapshot?.viewableBranches ??
      const []) {
    if (branch.id == slot.state.query.branchId) return branch.name;
  }
  return CashboxKeys.unknown.tr(context: slot.context);
}
