import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/age_groups/domain/entity/age_group.dart';
import 'package:accounting_software/app/features/catalog/age_groups/domain/entity/age_group_list_query.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/cubit/age_groups_list/age_groups_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/localization/age_groups_keys.dart';

Widget ageGroupCounts(
  CrudSlotContext<AgeGroup, AgeGroupListQuery, AgeGroupsListCubit> slot,
) {
  final query = slot.state.query;
  return ListQueryStats<AgeGroupStatusFilter>(
    requestKey: (
      slot.cubit,
      query.copyWith(status: AgeGroupStatusFilter.all, page: 1, pageSize: 1),
    ),
    refreshing: slot.state.isRefreshing,
    selected: query.status,
    items: const [
      StatItem(
        labelKey: AgeGroupsKeys.active,
        value: null,
        icon: AppIcons.check,
        tone: AppBadgeTone.success,
        filter: AgeGroupStatusFilter.active,
      ),
      StatItem(
        labelKey: AgeGroupsKeys.inactive,
        value: null,
        icon: AppIcons.close,
        tone: AppBadgeTone.neutral,
        filter: AgeGroupStatusFilter.inactive,
      ),
    ],
    loadCounts: () => slot.cubit.countByStatus(query),
    onSelected: (status) => slot.cubit.setStatus(
      status == query.status ? AgeGroupStatusFilter.all : status,
    ),
  );
}
