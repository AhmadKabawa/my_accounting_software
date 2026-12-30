import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';

import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';
import 'admin_keys.dart';
import 'admin_list_cubit.dart';
import 'admin_widgets.dart';
import 'routing/admin_routes.dart';

part 'admin_list_filters.part.dart';

class AdminListPage extends StatefulWidget {
  const AdminListPage({
    super.key,
    required this.kind,
    required this.repository,
    required this.access,
    required this.flash,
  });
  final AdminList kind;
  final AdminRepository repository;
  final AccessCubit access;
  final FlashMessages flash;

  @override
  State<AdminListPage> createState() => _AdminListPageState();
}

class _AdminListPageState extends State<AdminListPage> {
  List<List<AdminChoice>>? _loadedFilters;

  bool get users => widget.kind == AdminList.users;
  late final Future<List<List<AdminChoice>>>? _filters = users
      ? Future.wait<List<AdminChoice>>([
          widget.repository.roleChoices(),
          widget.repository.branchChoices(),
        ]).then((result) {
          _loadedFilters = result;
          return result;
        })
      : null;

  Future<void> _open(
    BuildContext context,
    AdminListCubit cubit,
    AdminIndexRow row,
  ) async {
    await context.pushNamed(
      users ? AdminRoutes.user.name : AdminRoutes.role.name,
      pathParameters: {'id': row.id},
    );
    if (!cubit.isClosed) await cubit.refresh();
  }

  @override
  Widget build(BuildContext context) => CrudListScreen(
    config:
        CrudListConfig<
          AdminIndexRow,
          AdminQuery,
          AdminListCubit,
          PagedMutationKind
        >(
          screenId: users ? 'admin.users' : 'admin.roles',
          titleKey: users ? AdminKeys.users : AdminKeys.roles,
          manageAccess: AdminRoutes.permission,
          searchHintKey: users ? AdminKeys.searchUsers : AdminKeys.searchRoles,
          addLabelKey: users ? AdminKeys.addUser : AdminKeys.addRole,
          createCubit: () => AdminListCubit(
            widget.kind,
            widget.repository,
            widget.access,
            widget.flash,
          ),
          rowId: (row) => row.id,
          itemLabel: (row) => row.code,
          capabilities: CrudCapabilities(
            showAddAction: users || adminIsSuper(widget.access),
            showRowActions: false,
            duplicate: false,
            bulkSelection: false,
          ),
          viewModes: const [AppViewMode.table, AppViewMode.cards],
          onAdd: (context) async {
            final cubit = context.read<AdminListCubit>();
            await context.pushNamed(
              users ? AdminRoutes.newUser.name : AdminRoutes.newRole.name,
            );
            if (!cubit.isClosed) await cubit.refresh();
          },
          sort: CrudSortConfig(
            options: [
              FilterBarSortOption(
                key: 'code',
                label: users ? AdminKeys.username : AdminKeys.code,
              ),
              FilterBarSortOption(
                key: 'secondary',
                label: users ? AdminKeys.created : AdminKeys.name,
              ),
            ],
            maxSorts: 1,
            current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
            tableKey: (q) => q.sort.name,
            tableAscending: (q) => q.ascending,
            apply: (c, sorts) => _sort(c, sorts.firstOrNull),
            applyTable: (cubit, sort) =>
                _sort(cubit, FilterBarSort(sort.key, sort.ascending)),
          ),
          onPageSizeChanged: (c, size) =>
              c.query(c.state.query.change(pageSize: size)),
          statsBuilder: (slot) {
            final q = slot.state.query;
            return ListQueryStats<bool>(
              requestKey: (slot.cubit, q.search, q.role, q.branch),
              items: const [
                StatItem(
                  labelKey: AdminKeys.active,
                  value: null,
                  icon: AppIcons.check,
                  tone: AppBadgeTone.success,
                  filter: true,
                ),
                StatItem(
                  labelKey: AdminKeys.inactive,
                  value: null,
                  icon: AppIcons.close,
                  tone: AppBadgeTone.neutral,
                  filter: false,
                ),
              ],
              loadCounts: () => slot.cubit.counts(q),
              selected: q.active,
              refreshing: slot.state.isRefreshing,
              onSelected: (v) => slot.cubit.query(
                q.change(active: q.active == v ? null : v, changeActive: true),
              ),
            );
          },
          breadcrumb: (_) => AppBreadcrumb(
            items: [
              AppBreadcrumbItem(
                label: users ? AdminKeys.users : AdminKeys.roles,
              ),
            ],
          ),
          filterControls: _adminFilters,
          activeFilters: _adminChips,
          dataSection: (data) =>
              CrudDataSection<AdminIndexRow, AdminQuery, AdminListCubit>(
                data: data,
                labels: CrudLabels(
                  edit: users ? AdminKeys.user : AdminKeys.role,
                ),
                icon: AppIcons.person,
                emptyTitleKey: users
                    ? AdminKeys.emptyUsers
                    : AdminKeys.emptyRoles,
                emptyDescriptionKey: users
                    ? AdminKeys.emptyUsers
                    : AdminKeys.emptyRoles,
                noResultsTitleKey: AdminKeys.noResults,
                noResultsDescriptionKey: AdminKeys.filter,
                columns: [
                  DataTableColumn(
                    labelKey: users ? AdminKeys.username : AdminKeys.code,
                    sortKey: 'code',
                    priority: DataTableColumnPriority.primary,
                    cellBuilder: (context, row) => adminText(row.code),
                  ),
                  DataTableColumn(
                    labelKey: AdminKeys.name,
                    sortKey: users ? null : 'secondary',
                    cellBuilder: (context, row) => adminText(row.name),
                  ),
                  if (users)
                    DataTableColumn(
                      labelKey: AdminKeys.created,
                      sortKey: 'secondary',
                      cellBuilder: (context, row) =>
                          adminText(adminDate(context, row.secondary)),
                    ),
                  if (!users)
                    DataTableColumn(
                      labelKey: AdminKeys.role,
                      cellBuilder: (context, row) => AppText(
                        row.system ? AdminKeys.system : AdminKeys.custom,
                      ),
                    ),
                  DataTableColumn(
                    labelKey: AdminKeys.status,
                    cellBuilder: (context, row) => adminStatus(row.active),
                  ),
                ],
                cardBuilder: (_, row) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    adminText(row.code),
                    adminText(row.name),
                    if (!users && row.system) const AppText(AdminKeys.system),
                    adminStatus(row.active),
                  ],
                ),
                onRowTap: (row) {
                  if (data.context case final context?)
                    _open(context, data.cubit, row);
                },
                extraRowActions: (context, row) => [
                  AppRowAction(
                    icon: AppIcons.person,
                    labelKey: users ? AdminKeys.user : AdminKeys.role,
                    onPressed: () => _open(context, data.cubit, row),
                  ),
                ],
              ),
        ),
  );

  void _sort(AdminListCubit cubit, FilterBarSort? sort) => cubit.query(
    cubit.state.query.change(
      sort: sort?.key == 'secondary' ? AdminSort.secondary : AdminSort.code,
      ascending: sort?.ascending ?? true,
    ),
  );
}
