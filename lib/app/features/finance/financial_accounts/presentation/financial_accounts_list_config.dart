import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/dialogs/financial_account_editor.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_stats_cubit.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_list_controls.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/widgets/financial_account_row_view.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

CrudListConfig<
  FinancialAccountRow,
  FinancialAccountQuery,
  FinancialAccountsCubit,
  PagedMutationKind
>
financialAccountsListConfig(
  FinancialAccountsCubit Function() create,
) => CrudListConfig(
  screenId: 'finance.accounts',
  titleKey: FinancialAccountKeys.accounts,
  manageAccess: Permissions.finance.manage,
  searchHintKey: FinancialAccountKeys.search,
  addLabelKey: FinancialAccountKeys.add,
  createCubit: create,
  onAdd: (context) => _edit(context, context.read<FinancialAccountsCubit>()),
  rowId: (row) => row.account.id,
  itemLabel: (row) => row.account.draft.name,
  sort: financialAccountSort(),
  filterControls: (_) => const [],
  activeFilters: financialAccountActiveFilters,
  providersWrapper: (child) => BlocProvider<FinancialAccountStatsCubit>(
    create: (_) =>
        sl<FinancialAccountStatsCubit>()..load(const FinancialAccountQuery()),
    child: child,
  ),
  onQueryChanged: (context, query) =>
      context.read<FinancialAccountStatsCubit>().load(query),
  onMutated: (context) => context.read<FinancialAccountStatsCubit>().load(
    context.read<FinancialAccountsCubit>().state.query,
  ),
  statsBuilder: (slot) =>
      BlocBuilder<FinancialAccountStatsCubit, FinancialAccountStatsState>(
        builder: (context, stats) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListStatsBar<FinancialAccountStatsFilter>(
              items: [
                StatItem(
                  labelKey: FinancialAccountKeys.all,
                  value: stats.total?.toString(),
                  icon: AppIcons.cash,
                  tone: AppBadgeTone.info,
                  filter: FinancialAccountStatsFilter.all,
                ),
                StatItem(
                  labelKey: FinancialAccountKeys.active,
                  value: stats.active?.toString(),
                  icon: AppIcons.success,
                  tone: AppBadgeTone.success,
                  filter: FinancialAccountStatsFilter.active,
                ),
                StatItem(
                  labelKey: FinancialAccountKeys.inactive,
                  value: stats.inactive?.toString(),
                  icon: AppIcons.block,
                  tone: AppBadgeTone.neutral,
                  filter: FinancialAccountStatsFilter.inactive,
                ),
              ],
              selected: slot.state.query.active == null
                  ? FinancialAccountStatsFilter.all
                  : slot.state.query.active!
                  ? FinancialAccountStatsFilter.active
                  : FinancialAccountStatsFilter.inactive,
              loading: stats.loading,
              onSelected: (filter) => slot.cubit.setQuery(
                slot.state.query.copyWith(
                  page: 1,
                  active: filter == FinancialAccountStatsFilter.all
                      ? null
                      : filter == FinancialAccountStatsFilter.active,
                  clearActive: filter == FinancialAccountStatsFilter.all,
                ),
              ),
            ),
            ListStatsBar<FinancialAccountType>(
              items: [
                StatItem(
                  labelKey: FinancialAccountKeys.cash,
                  value: stats.cash?.toString(),
                  icon: AppIcons.cash,
                  tone: AppBadgeTone.info,
                  filter: FinancialAccountType.cash,
                ),
                StatItem(
                  labelKey: FinancialAccountKeys.bank,
                  value: stats.bank?.toString(),
                  icon: AppIcons.cash,
                  tone: AppBadgeTone.info,
                  filter: FinancialAccountType.bank,
                ),
              ],
              selected: slot.state.query.type,
              loading: stats.loading,
              onSelected: (type) => slot.cubit.setQuery(
                slot.state.query.copyWith(page: 1, type: type),
              ),
            ),
          ],
        ),
      ),
  breadcrumb: (_) =>
      const FinanceBreadcrumb(section: FinancialAccountKeys.accounts),
  capabilities: const CrudCapabilities(
    duplicate: false,
    bulkSelection: false,
    showRowActions: false,
  ),
  viewModes: const [AppViewMode.cards, AppViewMode.table],
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  headerExtras: (slot) => [
    if (!slot.canManage) const AppBadge(label: FinancialAccountKeys.readOnly),
    if (!slot.cubit.access.seeBalances ||
        slot.state.result?.items.any((row) => row.balance == null) == true)
      const AppText(FinancialAccountKeys.balanceUnavailable),
    if (slot.state.result?.items.isNotEmpty == true &&
        slot.state.result?.items.first.balanceFailure != null)
      InlineBanner(
        messageKey: slot.state.result!.items.first.balanceFailure!.messageKey,
        variant: InlineBannerVariant.warning,
      ),
  ],
  dataSection: (data) => AppMoneyDisplayBatch(
    kind: AppMoneyBatchKind.book,
    amounts: [
      if (data.cubit.access.seeBalances)
        for (final row in data.rows)
          if (row.balance case final balance?) ...[
            balance.balance,
            balance.totalIn,
            balance.totalOut,
          ],
    ],
    child:
        CrudDataSection<
          FinancialAccountRow,
          FinancialAccountQuery,
          FinancialAccountsCubit
        >(
          data: data,
          labels: const CrudLabels(edit: FinancialAccountKeys.edit),
          icon: AppIcons.cash,
          emptyTitleKey: FinancialAccountKeys.empty,
          emptyDescriptionKey: FinancialAccountKeys.emptyDescription,
          noResultsTitleKey: FinancialAccountKeys.noResults,
          noResultsDescriptionKey: FinancialAccountKeys.emptyDescription,
          columns: financialAccountColumns(data.cubit),
          cardBuilder: (_, row) => financialAccountCard(row, data.cubit),
          extraRowActions: (context, row) => [
            if (data.cubit.access.canWrite(
              row.account.draft.source.branchId,
            )) ...[
              AppRowAction(
                icon: AppIcons.edit,
                labelKey: FinancialAccountKeys.edit,
                onPressed: data.busyIds.contains(row.account.id)
                    ? null
                    : () => _edit(context, data.cubit, row.account),
              ),
              AppRowAction(
                icon: row.account.active ? AppIcons.close : AppIcons.check,
                labelKey: row.account.active
                    ? FinancialAccountKeys.deactivate
                    : FinancialAccountKeys.activate,
                onPressed: data.busyIds.contains(row.account.id)
                    ? null
                    : () => _toggle(context, data.cubit, row.account),
              ),
            ],
          ],
        ),
  ),
);

Future<void> _edit(
  BuildContext context,
  FinancialAccountsCubit cubit, [
  FinancialAccount? row,
]) async {
  if (!cubit.access.canWrite(row?.draft.source.branchId)) return;
  await showAppFormDialog<FinancialAccount>(
    context,
    (_) => FinancialAccountEditor(cubit: cubit, original: row),
  );
}

Future<void> _toggle(
  BuildContext context,
  FinancialAccountsCubit cubit,
  FinancialAccount row,
) async {
  await showConfirmDialog(
    context,
    titleKey: row.active
        ? FinancialAccountKeys.deactivate
        : FinancialAccountKeys.activate,
    messageKey: FinancialAccountKeys.confirmStatus,
    severity: ConfirmDialogSeverity.warning,
    onConfirm: () async => (await cubit.toggle(
      row,
    )).fold((failure) => failure.messageKey, (_) => null),
  );
}
