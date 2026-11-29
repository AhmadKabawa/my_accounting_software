part of 'size_groups_list_config.dart';

Widget _sizeGroupsDataSection(
  CrudDataContext<SizeGroup, SizeGroupListQuery, SizeGroupsListCubit> data,
  int systemId,
  SizeRouteContext? labels,
) =>
BlocBuilder<GenderOptionsCubit, GenderOptionsState>(
            builder: (context, genderState) {
              final genderNames = genderNamesById(genderState.genders);
              return CrudDataSection<
                SizeGroup,
                SizeGroupListQuery,
                SizeGroupsListCubit
              >(
                data: data,
                onRowTap: (group) =>
                    _openSizes(data.context, systemId, group, labels),
                extraRowActions: (context, group) => [
                  AppRowAction(
                    icon: AppIcons.chevronEnd,
                    labelKey: SizeSystemsKeys.openSizes,
                    onPressed: () =>
                        _openSizes(context, systemId, group, labels),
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
                labels: _labels,
                statusColumn: CrudStatusColumnConfig<SizeGroup>(
                  labelKey: SizeSystemsKeys.status,
                  isActive: (group) => group.isActive,
                  badgeBuilder: (_, group) => AppStatusBadge(
                    isActive: group.isActive,
                    activeLabel: SizeSystemsKeys.active,
                    inactiveLabel: SizeSystemsKeys.inactive,
                  ),
                ),
                cardBuilder: (context, group) =>
                    _card(context, group, genderNames),
                icon: AppIcons.sizeSystems,
                emptyTitleKey: SizeSystemsKeys.emptyGroups,
                emptyDescriptionKey: SizeSystemsKeys.emptyGroupsDescription,
                noResultsTitleKey: SizeSystemsKeys.noResults,
                noResultsDescriptionKey: SizeSystemsKeys.noResultsDescription,
              );
            },
          );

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
