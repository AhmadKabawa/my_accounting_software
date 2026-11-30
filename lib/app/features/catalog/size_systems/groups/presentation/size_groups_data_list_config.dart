import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/size_group.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/size_group_list_query.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/presentation/cubit/gender_options/gender_options_cubit.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/presentation/cubit/size_groups_list/size_groups_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/localization/size_systems_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/size_delete_policy.dart';

Widget sizeGroupsDataListSection(
  CrudDataContext<SizeGroup, SizeGroupListQuery, SizeGroupsListCubit> data, {
  required int systemId,
  required SizeRouteContext? labels,
  required CrudLabels crudLabels,
}) => BlocBuilder<GenderOptionsCubit, GenderOptionsState>(
  builder: (context, genderState) {
    final genderNames = genderNamesById(genderState.genders);
    return CrudDataSection<SizeGroup, SizeGroupListQuery, SizeGroupsListCubit>(
      data: data,
      onRowTap: (group) => _openSizes(data.context, systemId, group, labels),
      extraRowActions: (context, group) => [
        AppRowAction(
          icon: AppIcons.chevronEnd,
          labelKey: SizeSystemsKeys.openSizes,
          onPressed: () => _openSizes(context, systemId, group, labels),
        ),
      ],
      columns: [
        DataTableColumn(
          labelKey: SizeSystemsKeys.nameField,
          sortKey: 'name',
          priority: DataTableColumnPriority.primary,
          flex: 3,
          cellBuilder: (_, group) => AppText.raw(group.name),
        ),
        DataTableColumn(
          labelKey: SizeSystemsKeys.code,
          sortKey: 'code',
          priority: DataTableColumnPriority.secondary,
          flex: 2,
          cellBuilder: (_, group) => Directionality(
            textDirection: TextDirection.ltr,
            child: ValueOrDash(value: group.code),
          ),
        ),
        DataTableColumn(
          labelKey: SizeSystemsKeys.gender,
          priority: DataTableColumnPriority.secondary,
          cellBuilder: (context, group) =>
              ValueOrDash(value: genderNames[group.genderId]),
        ),
        DataTableColumn(
          labelKey: SizeSystemsKeys.sizeCount,
          numeric: true,
          priority: DataTableColumnPriority.secondary,
          cellBuilder: (_, group) =>
              ValueOrDash(value: group.sizeCount?.toString()),
        ),
        DataTableColumn(
          labelKey: SizeSystemsKeys.productTypeCount,
          numeric: true,
          priority: DataTableColumnPriority.secondary,
          cellBuilder: (_, group) =>
              ValueOrDash(value: group.productTypeCount?.toString()),
        ),
      ],
      labels: crudLabels,
      statusColumn: CrudStatusColumnConfig<SizeGroup>(
        labelKey: SizeSystemsKeys.status,
        isActive: (group) => group.isActive,
        badgeBuilder: (_, group) => AppStatusBadge(
          isActive: group.isActive,
          activeLabel: SizeSystemsKeys.active,
          inactiveLabel: SizeSystemsKeys.inactive,
        ),
      ),
      cardBuilder: (context, group) => _card(context, group, genderNames),
      icon: AppIcons.sizeSystems,
      emptyTitleKey: SizeSystemsKeys.emptyGroups,
      emptyDescriptionKey: SizeSystemsKeys.emptyGroupsDescription,
      noResultsTitleKey: SizeSystemsKeys.noResults,
      noResultsDescriptionKey: SizeSystemsKeys.noResultsDescription,
    );
  },
);

void _openSizes(
  BuildContext? context,
  int systemId,
  SizeGroup group,
  SizeRouteContext? labels,
) {
  if (context == null) return;
  context.go(
    SizeSystemsRoutes.sizes(systemId, group.id),
    extra: SizeRouteContext(
      systemName: labels?.systemName,
      groupName: group.name,
    ),
  );
}

Widget _card(
  BuildContext context,
  SizeGroup group,
  Map<int, String> genderNames,
) => CrudCard(
  title: group.name,
  subtitle: group.code,
  subtitleDirection: TextDirection.ltr,
  status: AppStatusBadge(
    isActive: group.isActive,
    activeLabel: SizeSystemsKeys.active,
    inactiveLabel: SizeSystemsKeys.inactive,
  ),
  info: [
    CrudCardInfo(
      label: SizeSystemsKeys.gender,
      value:
          genderNames[group.genderId] ??
          CommonKeys.noValue.tr(context: context),
    ),
    CrudCardInfo(
      label: SizeSystemsKeys.sizeCount,
      value:
          group.sizeCount?.toString() ??
          CommonKeys.noValue.tr(context: context),
    ),
    CrudCardInfo(
      label: SizeSystemsKeys.productTypeCount,
      value:
          group.productTypeCount?.toString() ??
          CommonKeys.noValue.tr(context: context),
    ),
  ],
);
