import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';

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

List<Widget> cashboxFilters<T, C extends CashboxPagedCubit<T>>(
  CrudSlotContext<T, CashboxQuery, C> slot,
) => [
  Wrap(
    spacing: slot.context.ui.spacing.xs,
    runSpacing: slot.context.ui.spacing.xs,
    children: [
      for (final active in <bool?>[null, true, false])
        AppButton(
          active == null ? CashboxKeys.all :
              active ? CashboxKeys.active : CashboxKeys.inactive,
          variant: slot.state.query.active == active
              ? AppButtonVariant.primary : AppButtonVariant.outlined,
          onPressed: () => slot.cubit.setQuery(
            slot.state.query.copyWith(
              page: 1, active: active, clearActive: active == null,
            ),
          ),
        ),
    ],
  ),
];

List<FilterBarFilter> cashboxActiveFilters<T, C extends CashboxPagedCubit<T>>(
  CrudSlotContext<T, CashboxQuery, C> slot,
) => [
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


