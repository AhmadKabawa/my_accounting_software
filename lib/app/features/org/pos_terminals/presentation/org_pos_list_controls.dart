import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:flutter/material.dart';

import '../domain/org_pos_models.dart';
import 'localization/org_pos_keys.dart';
import 'org_pos_list_cubit.dart';

AppKey orgPosStatusLabel(OrgPosStatus status) => switch (status) {
  OrgPosStatus.active => OrgPosKeys.active,
  OrgPosStatus.inactive => OrgPosKeys.inactive,
  OrgPosStatus.assigned => OrgPosKeys.assigned,
  OrgPosStatus.unassigned => OrgPosKeys.unassigned,
  OrgPosStatus.noAccount => OrgPosKeys.noAccount,
};

AppKey _sortLabel(OrgPosSort sort) => switch (sort) {
  OrgPosSort.name => OrgPosKeys.nameLabel,
  OrgPosSort.code => OrgPosKeys.code,
  OrgPosSort.employeeName => OrgPosKeys.employee,
  OrgPosSort.username => OrgPosKeys.username,
};

CrudSortConfig<OrgPosQuery, OrgPosListCubit> orgPosSort(OrgPosTab tab) {
  final fields = tab == OrgPosTab.terminals
      ? [OrgPosSort.name, OrgPosSort.code]
      : [OrgPosSort.employeeName, OrgPosSort.username];

  void setSort(OrgPosListCubit cubit, String key, bool ascending) {
    final field = fields.firstWhere(
      (field) => field.name == key,
      orElse: () => fields.first,
    );
    cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        sort: SortCriteria.single(
          field,
          direction: ascending
              ? SortDirection.ascending
              : SortDirection.descending,
        ),
      ),
    );
  }

  return CrudSortConfig(
    options: [
      for (final field in fields)
        FilterBarSortOption(key: field.name, label: _sortLabel(field)),
    ],
    maxSorts: 1,
    current: (query) => [
      for (final sort in query.sort.criteria)
        FilterBarSort(sort.field.name, sort.ascending),
    ],
    tableKey: (query) => query.sort.criteria.firstOrNull?.field.name,
    tableAscending: (query) =>
        query.sort.criteria.firstOrNull?.ascending ?? true,
    apply: (cubit, sorts) => setSort(
      cubit,
      sorts.firstOrNull?.key ?? fields.first.name,
      sorts.firstOrNull?.ascending ?? true,
    ),
    applyTable: (cubit, sort) => setSort(cubit, sort.key, sort.ascending),
  );
}

Widget orgPosStats(OrgPosListCubit cubit, OrgPosQuery query, bool loading) {
  if (cubit.tab == OrgPosTab.cashiers && query.terminal == null) {
    return const SizedBox.shrink();
  }
  final statuses = cubit.tab == OrgPosTab.terminals
      ? [OrgPosStatus.active, OrgPosStatus.inactive]
      : [
          OrgPosStatus.assigned,
          OrgPosStatus.unassigned,
          OrgPosStatus.noAccount,
        ];
  return ValueListenableBuilder<Map<OrgPosStatus, int>?>(
    valueListenable: cubit.counts,
    builder: (_, counts, _) => ListStatsBar<OrgPosStatus>(
      items: [
        for (final status in statuses)
          StatItem(
            labelKey: orgPosStatusLabel(status),
            value: counts?[status]?.toString(),
            icon:
                status == OrgPosStatus.active || status == OrgPosStatus.assigned
                ? AppIcons.check
                : AppIcons.info,
            tone:
                status == OrgPosStatus.active || status == OrgPosStatus.assigned
                ? AppBadgeTone.success
                : AppBadgeTone.neutral,
            filter: status,
          ),
      ],
      selected: query.status,
      loading: loading,
      onSelected: (status) => cubit.setQuery(
        query.copyWith(
          page: 1,
          status: status,
          clearStatus: status == query.status,
        ),
      ),
    ),
  );
}
