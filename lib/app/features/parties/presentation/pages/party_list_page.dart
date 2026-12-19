import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/list_toolbar_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/party_list_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_balance_view.dart';

class PartyListPage extends StatelessWidget {
  const PartyListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PartyListCubit>();
    final supplier = cubit.kind == PartyKind.supplier;
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<PartyListCubit, PartyListState>(
          builder: (context, state) {
            final query = state.query;
            final sort = query.sort.criteria.first;
            final rows = state.rows;
            return ListPageTemplate(
              titleKey: supplier ? PartyKeys.suppliers : PartyKeys.customers,
              count: rows?.totalCount,
              primaryAction: cubit.access.write(cubit.kind)
                  ? AppButton(
                      supplier ? PartyKeys.newSupplier : PartyKeys.newCustomer,
                      icon: AppIcons.add,
                      onPressed: () => _new(context, cubit),
                    )
                  : const AppBadge(label: PartyKeys.readOnly),
              actions: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppButton(
                    CommonKeys.goHome,
                    variant: AppButtonVariant.outlined,
                    icon: AppIcons.back,
                    onPressed: () => context.goNamed(HomeRoutes.home.name),
                  ),
                  if (cubit.access.balancesRead)
                    const AppText(PartyKeys.balanceUnavailable),
                  if (state.balanceFailure != null)
                    InlineBanner(
                      messageKey: state.balanceFailure!.messageKey,
                      variant: InlineBannerVariant.warning,
                    ),
                ],
              ),
              toolbar: ListToolbarConfig(
                searchHintKey: supplier
                    ? PartyKeys.supplierSearch : PartyKeys.phoneSearch,
                searchDebounce: Duration.zero,
                onSearchChanged: cubit.search,
                onClearAll: () => cubit.load(const PartyQuery()),
                onRefresh: cubit.load,
                filterControls: [
                  Wrap(
                    spacing: context.ui.spacing.xs,
                    runSpacing: context.ui.spacing.xs,
                    children: [
                      for (final active in <bool?>[null, true, false])
                        AppButton(
                          active == null ? PartyKeys.all :
                              active ? PartyKeys.active : PartyKeys.inactive,
                          variant: query.active == active
                              ? AppButtonVariant.primary
                              : AppButtonVariant.outlined,
                          onPressed: () => cubit.load(query.copyWith(
                            page: 1, active: active, clearActive: active == null,
                          )),
                        ),
                    ],
                  ),
                ],
              ),
              dataTable: AppDataView<PartyRole>(
                rows: rows?.items ?? const [],
                rowId: (row) => row.id,
                columns: _columns(cubit, state),
                cardBuilder: (context, row) => _card(cubit, state, row),
                loading: state.loading,
                errorKey: state.failure?.messageKey,
                onRetry: cubit.load,
                emptyState: AppEmptyState(
                  icon: AppIcons.customers,
                  descriptionKey: PartyKeys.emptyDescription,
                  titleKey: query.search.isNotEmpty
                      ? PartyKeys.noResults
                      : supplier ? PartyKeys.emptySuppliers :
                          PartyKeys.emptyCustomers,
                ),
                sortKey: sort.field.name,
                sortAscending: sort.ascending,
                onSort: (sort) => cubit.load(query.copyWith(
                  page: 1,
                  sort: SortCriteria.single(
                    PartySort.values.byName(sort.key),
                    direction: sort.ascending
                        ? SortDirection.ascending : SortDirection.descending,
                  ),
                )),
                page: query.page,
                pageSize: query.pageSize,
                totalCount: rows?.totalCount ?? 0,
                onPageChanged: (page) => cubit.load(query.copyWith(page: page)),
                onPageSizeChanged: (size) =>
                    cubit.load(query.copyWith(page: 1, pageSize: size)),
                onRowTap: (row) => _detail(context, cubit, row.id),
                rowActionsBuilder: (context, row) => AppRowActions(
                  primary: [
                    AppRowAction(
                      icon: AppIcons.info, labelKey: PartyKeys.details,
                      onPressed: () => _detail(context, cubit, row.id),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<DataTableColumn<PartyRole>> _columns(
    PartyListCubit cubit, PartyListState state,
  ) => [
    DataTableColumn(
      labelKey: PartyKeys.partyName, sortKey: PartySort.partyName.name,
      priority: DataTableColumnPriority.primary,
      cellBuilder: (_, row) => _name(row),
    ),
    if (cubit.kind == PartyKind.supplier)
      DataTableColumn(
        labelKey: PartyKeys.company,
        cellBuilder: (_, row) => _text(row.draft.company),
      ),
    DataTableColumn(
      labelKey: PartyKeys.phone,
      cellBuilder: (_, row) => _text(row.party?.draft.phone),
    ),
    DataTableColumn(
      labelKey: PartyKeys.code, sortKey: PartySort.roleCode.name,
      cellBuilder: (_, row) => _text(row.draft.code),
    ),
    DataTableColumn(
      labelKey: PartyKeys.balance,
      cellBuilder: (_, row) => _balance(cubit, state, row),
    ),
    if (cubit.kind == PartyKind.customer && cubit.access.manage)
      DataTableColumn(
        labelKey: PartyKeys.credit,
        cellBuilder: (_, row) => _text(row.draft.creditLimit == null
            ? null : '${row.draft.creditLimit!.toPlainString()} '
                '${row.currency?.code ?? ''}'),
      ),
    DataTableColumn(
      labelKey: PartyKeys.active,
      cellBuilder: (_, row) => _status(row),
    ),
  ];

  Widget _card(PartyListCubit cubit, PartyListState state, PartyRole row) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _name(row),
          if (row.draft.company != null) _text(row.draft.company),
          _text(row.party?.draft.phone),
          if (cubit.kind == PartyKind.customer && cubit.access.manage)
            _text(row.draft.creditLimit == null
                ? null : '${row.draft.creditLimit!.toPlainString()} '
                    '${row.currency?.code ?? ''}'),
          _balance(cubit, state, row),
          _status(row),
        ],
      );

  Widget _name(PartyRole row) => row.party == null
      ? const AppText(PartyKeys.unavailableParty)
      : AppText.raw(row.party!.draft.name, type: AppTextType.titleMedium);

  Widget _text(String? text) => text == null || text.isEmpty
      ? const AppText(CommonKeys.noValue) : AppText.raw(text);

  Widget _status(PartyRole row) => AppBadge(
    label: row.active ? PartyKeys.active : PartyKeys.inactive,
    tone: row.active ? AppBadgeTone.success : AppBadgeTone.neutral,
  );

  Widget _balance(PartyListCubit cubit, PartyListState state, PartyRole row) =>
      PartyBalanceView(
        rows: state.balances.where((b) => b.partyId == row.partyId).toList(),
        allowed: cubit.access.balancesRead,
      );

  Future<void> _detail(BuildContext context, PartyListCubit cubit, int id) async {
    await context.pushNamed(
      cubit.kind == PartyKind.supplier
          ? PartiesRoutes.supplierDetails.name : PartiesRoutes.customerDetails.name,
      pathParameters: {'id': id.toString()},
    );
    if (!cubit.isClosed) await cubit.load();
  }

  Future<void> _new(BuildContext context, PartyListCubit cubit) async {
    final id = await context.pushNamed<int>(
      cubit.kind == PartyKind.supplier
          ? PartiesRoutes.newSupplier.name : PartiesRoutes.newCustomer.name,
    );
    if (cubit.isClosed || !context.mounted) return;
    if (id == null) {
      await cubit.load();
      return;
    }
    await _detail(context, cubit, id);
  }
}
