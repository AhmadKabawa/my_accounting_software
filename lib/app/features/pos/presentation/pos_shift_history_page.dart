import 'package:dartz/dartz.dart' show Unit;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../data/pos_repository.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_list_query.dart';
import '../domain/pos_models.dart';
import '../domain/pos_read_records.dart';
import '../domain/pos_shift_history.dart';
import 'pos_read_list_cubit.dart';
import 'routing/pos_routes.dart';

part 'pos_shift_history_filters.part.dart';

typedef _HistoryCubit = PosReadListCubit<PosShiftHistoryRecord>;
typedef _HistorySlot =
    CrudSlotContext<PosShiftHistoryRecord, PosListQuery, _HistoryCubit>;

class PosShiftHistoryPage extends StatelessWidget {
  const PosShiftHistoryPage({
    super.key,
    required this.repository,
    required this.messages,
    this.fromSale = false,
  });
  final PosRepository repository;
  final FlashMessages messages;
  final bool fromSale;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    builder: (context, access) => Scaffold(
      body: SafeArea(
        child:
            CrudListScreen<
              PosShiftHistoryRecord,
              PosListQuery,
              _HistoryCubit,
              Unit
            >(key: ValueKey(access), config: _config()),
      ),
    ),
  );

  CrudListConfig<PosShiftHistoryRecord, PosListQuery, _HistoryCubit, Unit>
  _config() => CrudListConfig(
    screenId: 'pos.shift.history',
    titleKey: PosKeys.shiftHistory,
    manageAccess: PosRoutes.historyRead,
    searchHintKey: PosKeys.shiftHistorySearch,
    addLabelKey: PosKeys.shiftHistory,
    createCubit: () => _HistoryCubit(
      query: const PosListQuery(sort: PosListSort.opened),
      messages: messages,
      loadPage: (query) async {
        final json = await repository.rpc('pos_shift_history', {
          'p_query': {
            'search': query.search,
            'sort': query.order,
            'limit': query.pageSize,
            'offset': query.offset,
            if (query.from case final date?) 'from': DateOnly.toApiString(date),
            if (query.through case final date?)
              'through': DateOnly.toApiString(date),
            if (query.cashier case final id?) 'cashier_id': id,
            if (query.terminal case final id?) 'terminal_id': id,
            if (query.status case final status?) 'status': status,
          },
        });
        final page = posReadPage(json, query, PosShiftHistoryRecord.fromJson);
        return (
          page: page,
          counts: [page.totalCount, json['open_count'] as int],
        );
      },
    ),
    rowId: (row) => row.id,
    itemLabel: (row) => row.terminal,
    capabilities: const CrudCapabilities(
      showAddAction: false,
      showRowActions: false,
      duplicate: false,
      bulkSelection: false,
    ),
    viewModes: const [AppViewMode.table, AppViewMode.cards],
    breadcrumb: (context) => AppBreadcrumb(
      items: [
        if (fromSale)
          AppBreadcrumbItem(
            label: PosKeys.backToSale,
            onTap: () {
              if (context.canPop()) context.pop();
            },
          ),
        const AppBreadcrumbItem(label: PosKeys.shiftHistory),
      ],
    ),
    statsBuilder: (slot) => ListQueryStats<PosKeys>(
      requestKey: (slot.cubit, slot.state.query.copyWith(pageSize: 1)),
      refreshing: slot.state.isRefreshing,
      items: const [
        StatItem(
          labelKey: PosKeys.shiftHistory,
          value: null,
          icon: AppIcons.sale,
          tone: AppBadgeTone.neutral,
        ),
        StatItem(
          labelKey: PosKeys.openSessions,
          value: null,
          icon: AppIcons.cash,
          tone: AppBadgeTone.neutral,
        ),
      ],
      loadCounts: () => slot.cubit.counts(slot.state.query),
    ),
    sort: posListSort<PosShiftHistoryRecord>(const [
      FilterBarSortOption(key: 'opened', label: PosKeys.shiftOpened),
      FilterBarSortOption(key: 'closed', label: PosKeys.shiftClosedAt),
    ], PosListSort.opened),
    filterControls: (slot) => _historyFilters(slot, repository),
    activeFilters: _historyFilterChips,
    onPageSizeChanged: (cubit, size) =>
        cubit.apply(cubit.state.query.copyWith(pageSize: size)),
    dataSection: _historyResults,
  );
}

Widget _historyResults(
  CrudDataContext<PosShiftHistoryRecord, PosListQuery, _HistoryCubit> data,
) => CrudDataSection<PosShiftHistoryRecord, PosListQuery, _HistoryCubit>(
  data: data,
  labels: const CrudLabels(edit: PosKeys.shiftHistoryDetail),
  icon: AppIcons.cash,
  emptyTitleKey: PosKeys.noShiftHistory,
  emptyDescriptionKey: PosKeys.noShiftHistory,
  noResultsTitleKey: PosKeys.noMatchingShifts,
  noResultsDescriptionKey: PosKeys.shiftHistorySearch,
  onRowTap: (row) => data.context?.push<void>(PosRoutes.historyFor(row.id)),
  columns: [
    DataTableColumn(
      labelKey: PosKeys.shiftCashier,
      cellBuilder: (_, row) => ValueOrDash(value: row.cashier),
    ),
    DataTableColumn(
      labelKey: PosKeys.terminal,
      priority: DataTableColumnPriority.primary,
      cellBuilder: (_, row) => AppText.raw(row.terminal),
    ),
    DataTableColumn(
      labelKey: PosKeys.shiftOpened,
      sortKey: 'opened',
      cellBuilder: (_, row) => AppDateText(value: row.opened),
    ),
    DataTableColumn(
      labelKey: PosKeys.shiftClosedAt,
      sortKey: 'closed',
      cellBuilder: (_, row) => AppDateText(value: row.closed),
    ),
    DataTableColumn(
      labelKey: PosKeys.shiftStatus,
      cellBuilder: (_, row) => posHistoryStatus(row),
    ),
    DataTableColumn(
      labelKey: PosKeys.shiftInvoiceCount,
      numeric: true,
      cellBuilder: (_, row) => AppText.raw(row.invoices.toString()),
    ),
  ],
  cardBuilder: (context, row) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: context.ui.spacing.xs,
    children: [
      AppText.raw(row.terminal, type: AppTextType.titleMedium),
      ValueOrDash(value: row.cashier),
      AppText(PosKeys.shiftOpened),
      AppDateText(value: row.opened),
      AppText(PosKeys.shiftClosedAt),
      AppDateText(value: row.closed),
      posHistoryStatus(row),
      AppText.raw(
        PosKeys.shiftInvoiceCountValue.tr(
          context: context,
          namedArgs: {'count': row.invoices.toString()},
        ),
      ),
    ],
  ),
);

Widget posHistoryStatus(PosShiftHistoryRecord row) => AppBadge(
  label: row.isOpen ? PosKeys.shiftIsOpen : PosKeys.shiftIsClosed,
  tone: row.isOpen ? AppBadgeTone.success : AppBadgeTone.neutral,
);
