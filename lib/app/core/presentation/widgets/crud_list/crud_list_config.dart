import 'package:flutter/material.dart';

import '../app_menu/app_menu.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/list_add_action.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_bulk_config.dart';

part 'crud_list_contexts.part.dart';

/// Switches shared by every CRUD list. Defaults preserve the existing CRUD
/// behavior. Read-only lists can explicitly hide create and row-action
/// affordances.
class CrudCapabilities {
  const CrudCapabilities({
    this.showCount = true,
    this.showSearch = true,
    this.showRefresh = true,
    this.showStats = true,
    this.showAddAction = true,
    this.showRowActions = true,
    this.duplicate = true,
    this.bulkSelection = true,
  });

  final bool showCount;
  final bool showSearch;
  final bool showRefresh;
  final bool showStats;
  final bool showAddAction;
  final bool showRowActions;
  final bool duplicate;
  final bool bulkSelection;
}

/// Complete feature configuration for the reusable CRUD list frame.
///
/// Which field serves which purpose:
/// * Required adapters: identity ([screenId], titles, [manageAccess]),
///   [sort], [filterControls]/[activeFilters] and [dataSection].
/// * [flows]: row operations (add, edit, duplicate, delete, status) and their
///   confirmations. [bulk]: the standard bulk activate/deactivate/delete.
///   Each operation is optional (an entity without `is_active` leaves status
///   out of both). [onAdd] is only for a list without [flows].
/// * [capabilities]: switches shared by every list (count, add and row actions,
///   duplicate, bulk selection, search, refresh and statistics).
/// * [providersWrapper], [statsBuilder], [onMutated]/[isMutationEffect]:
///   feature-owned providers, statistics and their refresh.
/// * [headerExtras], [extraToolbarActions], [extraFilterControls],
///   [extraBulkActions], [emptyStateBuilder]: additions for one screen only;
///   never use them to re-implement what [flows] or [bulk] already do.
class CrudListConfig<
  T,
  Q extends PagedQuery<Q>,
  C extends PagedListCubit<T, Q, E>,
  E
> {
  const CrudListConfig({
    required this.screenId,
    required this.titleKey,
    required this.manageAccess,
    required this.searchHintKey,
    required this.addLabelKey,
    this.onAdd,
    required this.createCubit,
    required this.rowId,
    required this.itemLabel,
    required this.sort,
    required this.filterControls,
    required this.activeFilters,
    required this.breadcrumb,
    required this.dataSection,
    this.viewModes = const [
      AppViewMode.table,
      AppViewMode.cards,
      AppViewMode.grid,
    ],
    this.capabilities = const CrudCapabilities(),
    this.onMutated,
    this.isMutationEffect,
    this.providersWrapper,
    this.onQueryChanged,
    this.onPageSizeChanged,
    this.statsBuilder,
    this.headerExtras,
    this.addMenuEntries,
    this.addEnabled,
    this.addMenuTooltipKey,
    this.extraToolbarActions,
    this.toolbarViewSelector,
    this.extraFilterControls,
    this.extraBulkActions,
    this.emptyStateBuilder,
    this.flows,
    this.bulk,
    this.addLabelKeyForQuery,
    this.searchHintKeyForQuery,
  });

  final String screenId;
  final AppKey titleKey;
  final Permission manageAccess;
  final AppKey searchHintKey;
  final AppKey addLabelKey;

  /// Optional query-aware label; null preserves every existing screen.
  final AppKey Function(Q query)? addLabelKeyForQuery;

  /// Optional query-aware search hint; null preserves every existing screen.
  final AppKey Function(Q query)? searchHintKeyForQuery;

  AppKey addLabelFor(Q query) =>
      addLabelKeyForQuery?.call(query) ?? addLabelKey;

  AppKey searchHintFor(Q query) =>
      searchHintKeyForQuery?.call(query) ?? searchHintKey;
  final void Function(BuildContext context)? onAdd;
  final C Function() createCubit;
  final Object Function(T row) rowId;
  final String Function(T row) itemLabel;
  final CrudSortConfig<Q, C> sort;
  final List<Widget> Function(CrudSlotContext<T, Q, C> slot) filterControls;
  final List<FilterBarFilter> Function(CrudSlotContext<T, Q, C> slot)
  activeFilters;
  final Widget Function(BuildContext context) breadcrumb;
  final Widget Function(CrudDataContext<T, Q, C> data) dataSection;
  final List<AppViewMode> viewModes;
  final CrudCapabilities capabilities;
  final void Function(BuildContext context)? onMutated;
  final bool Function(E effect)? isMutationEffect;

  /// Wraps the engine with any feature-owned Bloc/Repository providers.
  final Widget Function(Widget child)? providersWrapper;
  final void Function(BuildContext context, Q query)? onQueryChanged;
  final void Function(C cubit, int pageSize)? onPageSizeChanged;

  final Widget Function(CrudSlotContext<T, Q, C> slot)? statsBuilder;
  final List<Widget> Function(CrudSlotContext<T, Q, C> slot)? headerExtras;
  final List<AppMenuEntry> Function(CrudSlotContext<T, Q, C> slot)?
  addMenuEntries;
  final bool Function(CrudSlotContext<T, Q, C> slot)? addEnabled;
  final AppKey? addMenuTooltipKey;
  final List<Widget> Function(CrudSlotContext<T, Q, C> slot)?
  extraToolbarActions;
  final List<Widget> Function(CrudSlotContext<T, Q, C> slot)?
  extraFilterControls;
  final List<BulkAction> Function(
    CrudSlotContext<T, Q, C> slot,
    List<T> selected,
  )?
  extraBulkActions;
  final Widget Function(BuildContext context)? emptyStateBuilder;
  final Widget Function(CrudSlotContext<T, Q, C> slot)? toolbarViewSelector;
  final CrudFlowsConfig<T, C>? flows;
  final CrudBulkConfig<T, C>? bulk;
}
