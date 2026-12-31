import 'dart:async';
import 'package:dartz/dartz.dart' show Unit;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_portal_models.dart';
import 'localization/pos_floor_keys.dart';
import 'pos_controller.dart';
import 'pos_floor_cubit.dart';
import 'pos_floor_review.dart';

class PosFloorOrders extends StatefulWidget {
  const PosFloorOrders({
    super.key,
    required this.controller,
    required this.open,
    required this.onSale,
  });
  final PosController controller;
  final Future<void> Function(Future<void> Function()) open;
  final VoidCallback onSale;
  @override
  State<PosFloorOrders> createState() => _OrdersState();
}

class _OrdersState extends State<PosFloorOrders> {
  PosController get c => widget.controller;
  late final Timer timer;
  int? count;
  bool stale = false, showing = false;
  Future<void>? pending;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _poll();
    });
    timer = Timer.periodic(floorPollInterval, (_) => _poll());
  }

  void _poll() {
    if (!showing &&
        pending == null &&
        c.floorAllowed &&
        TickerMode.of(context)) {
      pending = _count().whenComplete(() => pending = null);
    }
  }

  Future<void> _count() async {
    try {
      final result = await c.floorInbox(const PosPortalInboxQuery(limit: 1));
      if (mounted && c.floorAllowed)
        setState(() {
          count = result.sentCount;
          stale = false;
        });
    } catch (_) {
      if (mounted) setState(() => stale = true);
    }
  }

  Future<void> _show() async {
    showing = true;
    try {
      await pending;
      if (!mounted || !c.floorReady) return;
      final sale = await showDialog<bool>(
        context: context,
        builder: (context) => BlocProvider.value(
          value: c.access,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: AppComponentSize.transactionDialogWidth.of(context),
              ),
              child: Dialog.fullscreen(
                child: SafeArea(
                  child: BlocBuilder<AccessCubit, AccessState>(
                    bloc: c.access,
                    builder: (context, _) => BlocBuilder<PosController, int>(
                      bloc: c,
                      builder: (context, _) => c.floorAllowed
                          ? _Inbox(c)
                          : AppButton(
                              PosKeys.backToSale,
                              onPressed: () => Navigator.pop(context),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      if (mounted && sale == true) widget.onSale();
    } finally {
      showing = false;
      if (mounted) _poll();
    }
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppButton.raw(
    count == null && !stale
        ? PosFloorKeys.orders.tr(context: context)
        : (stale ? PosFloorKeys.stale : PosFloorKeys.count).tr(
            context: context,
            namedArgs: {
              'count': count?.toString() ?? CommonKeys.noValue.tr(context: context),
            },
          ),
    density: AppDensity.compact,
    size: AppButtonSize.small,
    variant: AppButtonVariant.outlined,
    onPressed: c.floorReady ? () => widget.open(_show) : null,
  );
}

class _Inbox extends StatelessWidget {
  const _Inbox(this.c);
  final PosController c;
  @override
  Widget build(BuildContext context) =>
      CrudListScreen<
        PosPortalInboxRow,
        PosPortalInboxQuery,
        PosFloorCubit,
        Unit
      >(
        config: CrudListConfig(
          screenId: 'pos.floor.orders',
          titleKey: PosFloorKeys.orders,
          manageAccess: const Permission('sales.create'),
          searchHintKey: PosFloorKeys.orderNo,
          addLabelKey: PosFloorKeys.orders,
          createCubit: () => PosFloorCubit(c),
          rowId: (row) => row.uuid,
          itemLabel: (row) => row.orderNo.toString(),
          capabilities: const CrudCapabilities(
            showAddAction: false,
            showRowActions: false,
            duplicate: false,
            bulkSelection: false,
          ),
          viewModes: const [AppViewMode.table, AppViewMode.cards],
          breadcrumb: (context) => AppBreadcrumb(
            items: [
              AppBreadcrumbItem(
                label: PosKeys.backToSale,
                onTap: () => Navigator.pop(context),
              ),
              const AppBreadcrumbItem(label: PosFloorKeys.orders),
            ],
          ),
          statsBuilder: (slot) => ListStatsBar.standard(
            selected: null,
            onSelected: null,
            loading: slot.state.isInitialLoading,
            items: [
              StatItem(
                labelKey: PosFloorKeys.results,
                value: slot.state.result?.totalCount.toString(),
                icon: AppIcons.sale,
                tone: AppBadgeTone.neutral,
              ),
              StatItem(
                labelKey: PosFloorKeys.waiting,
                value: slot.cubit.sent?.toString(),
                icon: AppIcons.cash,
                tone: AppBadgeTone.neutral,
              ),
            ],
          ),
          filterControls: (_) => const [],
          activeFilters: (_) => const [],
          sort: CrudSortConfig(
            options: const [
              FilterBarSortOption(key: 'sentAt', label: PosFloorKeys.sentAt),
              FilterBarSortOption(key: 'orderNo', label: PosFloorKeys.orderNo),
            ],
            current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
            tableKey: (q) => q.sort.name,
            tableAscending: (q) => q.ascending,
            apply: (cubit, sorts) => cubit.sort(
              sorts.firstOrNull?.key,
              sorts.firstOrNull?.ascending,
            ),
            applyTable: (cubit, sort) => cubit.sort(sort.key, sort.ascending),
          ),
          onPageSizeChanged: (cubit, size) => cubit.resize(size),
          dataSection: (data) =>
              CrudDataSection<
                PosPortalInboxRow,
                PosPortalInboxQuery,
                PosFloorCubit
              >(
                data: data,
                labels: const CrudLabels(edit: PosFloorKeys.orders),
                icon: AppIcons.sale,
                emptyTitleKey: PosFloorKeys.empty,
                emptyDescriptionKey: PosFloorKeys.orders,
                noResultsTitleKey: PosFloorKeys.noResults,
                noResultsDescriptionKey: PosFloorKeys.orderNo,
                onRowTap: (row) => reviewFloorOrder(context, row, data.cubit),
                columns: [
                  DataTableColumn(
                    labelKey: PosFloorKeys.orderNo,
                    sortKey: 'orderNo',
                    priority: DataTableColumnPriority.primary,
                    cellBuilder: (_, row) =>
                        AppText.raw(row.orderNo.toString()),
                  ),
                  DataTableColumn(
                    labelKey: PosFloorKeys.sentAt,
                    sortKey: 'sentAt',
                    cellBuilder: (_, row) => AppDateText(value: row.sentAt),
                  ),
                  DataTableColumn(
                    labelKey: PosFloorKeys.staff,
                    cellBuilder: (_, row) => AppText.raw(row.createdByName),
                  ),
                  DataTableColumn(
                    labelKey: PosFloorKeys.customer,
                    cellBuilder: (context, row) => AppText.raw(
                      row.customerName ?? CommonKeys.noValue.tr(context: context),
                    ),
                  ),
                  DataTableColumn(
                    labelKey: PosFloorKeys.pieces,
                    numeric: true,
                    cellBuilder: (_, row) =>
                        AppText.raw(row.pieceCount.toString()),
                  ),
                  DataTableColumn(
                    labelKey: PosKeys.shiftStatus,
                    cellBuilder: (_, row) => FloorStatus(row),
                  ),
                ],
                cardBuilder: (_, row) => FloorSummary(row),
              ),
        ),
      );
}
