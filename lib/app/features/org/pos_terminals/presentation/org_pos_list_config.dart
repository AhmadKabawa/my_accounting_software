import 'package:accounting_software/app/features/pricing/price_lists/presentation/routing/assignment_actions.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../domain/org_pos_models.dart';
import '../domain/org_pos_repository.dart';
import 'localization/org_pos_keys.dart';
import 'org_pos_list_controls.dart';
import 'org_pos_list_cubit.dart';
import 'org_pos_list_rows.dart';
import 'widgets/org_pos_picker.dart';

CrudListConfig<OrgPosRow, OrgPosQuery, OrgPosListCubit, PagedMutationKind>
orgPosListConfig(
  OrgPosTab tab,
  String branchName,
  OrgPosListCubit Function() create,
) {
  final cashierTab = tab == OrgPosTab.cashiers;
  return CrudListConfig(
    screenId: cashierTab ? 'org.posCashiers' : 'org.posTerminals',
    titleKey: OrgPosKeys.title,
    manageAccess: Permissions.pos.manage,
    searchHintKey: cashierTab
        ? OrgPosKeys.searchCashiers
        : OrgPosKeys.searchTerminals,
    addLabelKey: OrgPosKeys.add,
    createCubit: create,
    rowId: (row) => row.id,
    itemLabel: (row) => row.label,
    sort: orgPosSort(tab),
    breadcrumb: (context) => AppBreadcrumb(
      items: [
        AppBreadcrumbItem(
          label: NavKeys.organization,
          onTap: () => context.go(OrgRoutes.overview.path),
        ),
        const AppBreadcrumbItem(label: OrgPosKeys.title),
        AppBreadcrumbItem.text(label: branchName),
      ],
    ),
    capabilities: CrudCapabilities(
      showAddAction: !cashierTab,
      showRowActions: false,
      duplicate: false,
      bulkSelection: false,
    ),
    viewModes: const [AppViewMode.table, AppViewMode.cards],
    onAdd: cashierTab
        ? null
        : (context) async {
            final cubit = context.read<OrgPosListCubit>();
            if (!cubit.canManage) return;
            final saved = await context.push<bool>(
              OrgRoutes.newPosTerminal.path,
            );
            if (saved == true && !cubit.isClosed) await cubit.saved();
          },
    onPageSizeChanged: (cubit, size) =>
        cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
    toolbarViewSelector: (slot) => AppTabs(
      selectedIndex: tab.index,
      tabs: const [
        AppTab.selector(label: OrgPosKeys.title),
        AppTab.selector(label: OrgPosKeys.cashiers),
      ],
      onChanged: (index) {
        if (index != tab.index) {
          slot.context.goNamed(
            OrgRoutes.posTerminals.name,
            queryParameters: {
              if (index == OrgPosTab.cashiers.index) 'tab': 'cashiers',
            },
          );
        }
      },
    ),
    filterControls: (_) => const [],
    extraToolbarActions: (slot) => [
      AppIconButton(
        AppIcons.refresh,
        tooltipKey: CatalogUiKeys.refresh,
        onPressed: slot.state.isInitialLoading || slot.state.isRefreshing
            ? null
            : slot.cubit.refresh,
      ),
    ],
    headerExtras: (slot) => [
      if (!cashierTab) AssignmentButton(access: slot.cubit.access),
      if (cashierTab)
        OrgPosPicker<int>(
          label: OrgPosKeys.terminal,
          requiredField: true,
          enabled: slot.cubit.canManage,
          selected: slot.state.query.terminal,
          load: (search, page) => slot.cubit.repository.options(
            slot.cubit.branch,
            OrgPosReferenceKind.terminal,
            search,
            page,
          ),
          onChanged: (value) {
            if (value != null) {
              slot.cubit.setQuery(
                slot.state.query.copyWith(
                  terminal: value,
                  page: 1,
                  clearStatus: true,
                ),
              );
            }
          },
        ),
    ],
    activeFilters: (slot) => [
      if (slot.state.query.status case final status?)
        FilterBarFilter(
          id: status,
          label: OrgPosKeys.status,
          value: orgPosStatusLabel(status).tr(context: slot.context),
          onRemove: () => slot.cubit.setQuery(
            slot.state.query.copyWith(page: 1, clearStatus: true),
          ),
        ),
    ],
    statsBuilder: (slot) => orgPosStats(
      slot.cubit,
      slot.state.query,
      slot.state.isInitialLoading || slot.state.isRefreshing,
    ),
    dataSection: (data) => CrudDataSection(
      data: data,
      labels: const CrudLabels(edit: OrgPosKeys.edit),
      icon: cashierTab ? AppIcons.person : AppIcons.cash,
      emptyTitleKey: cashierTab
          ? data.query.terminal == null
                ? OrgPosKeys.selectTerminal
                : OrgPosKeys.emptyCashiers
          : OrgPosKeys.emptyTerminals,
      emptyDescriptionKey: cashierTab
          ? OrgPosKeys.cashiers
          : OrgPosKeys.description,
      noResultsTitleKey: OrgPosKeys.noResults,
      noResultsDescriptionKey: cashierTab
          ? OrgPosKeys.searchCashiers
          : OrgPosKeys.searchTerminals,
      columns: orgPosColumns(tab),
      cardBuilder: orgPosCard,
      extraRowActions: (context, row) => orgPosActions(context, data, row),
    ),
  );
}
