import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cost_editor_dialog.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_routes.dart';

class CostsScreen extends StatelessWidget {
  const CostsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<CostsListCubit>()..load(),
    child: const _CostsContent(),
  );
}

class _CostsContent extends StatelessWidget {
  const _CostsContent();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CostsListCubit, PagedListState<CostEntry, CostsQuery>>(
        builder: (context, state) {
          if (!sl<AccessCubit>().can(Permissions.costs.view)) {
            return const AppPageBody(
              child: AppText(CostsKeys.viewDenied),
            );
          }
          final cubit = context.read<CostsListCubit>();
          final result = state.result;
          return AppPageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AppText(
                        CostsKeys.title,
                        type: AppTextType.titleLarge,
                      ),
                    ),
                    AppButton(
                      CostsKeys.historyTitle,
                      variant: AppButtonVariant.outlined,
                      onPressed: () => context.push(CostsRoutes.history.path),
                    ),
                  ],
                ),
                if (state.failure != null && result != null) ...[
                  InlineBanner(
                    messageKey: state.failure!.messageKey,
                    variant: InlineBannerVariant.error,
                  ),
                  AppButton(
                    CommonKeys.retry,
                    variant: AppButtonVariant.outlined,
                    onPressed: cubit.refresh,
                  ),
                ],
                AppDataView<CostEntry>(
                  columns: [
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.product,
                      priority: DataTableColumnPriority.primary,
                      cellBuilder: (_, row) => AppText.raw(row.productName),
                    ),
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.sku,
                      cellBuilder: (_, row) => AppText.raw(row.sku),
                    ),
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.averageCost,
                      numeric: true,
                      sortKey: 'average_cost',
                      cellBuilder: (_, row) => AppText.raw(row.averageCost),
                    ),
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.lastPurchaseCost,
                      numeric: true,
                      sortKey: 'last_purchase_cost',
                      cellBuilder: (_, row) =>
                          row.lastPurchaseCost == null
                              ? const AppText(CommonKeys.noValue)
                              : AppText.raw(row.lastPurchaseCost!),
                    ),
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.editCost,
                      cellBuilder: (context, row) => sl<AccessCubit>().can(Permissions.costs.manage)
                          ? AppButton(
                              CostsKeys.editCost,
                              variant: AppButtonVariant.outlined,
                              onPressed: () async {
                                final saved = await showCostEditor(context, row);
                                if (saved && context.mounted) await cubit.onCostSaved();
                              },
                            )
                          : const AppText(CostsKeys.readOnly),
                    ),
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.editModelCost,
                      cellBuilder: (context, row) => sl<AccessCubit>().can(Permissions.costs.manage)
                          ? AppButton(
                              CostsKeys.editModelCost,
                              variant: AppButtonVariant.outlined,
                              onPressed: () async {
                                final saved = await showCostEditor(context, row, model: true);
                                if (saved && context.mounted) await cubit.onCostSaved();
                              },
                            )
                          : const AppText(CostsKeys.readOnly),
                    ),
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.currency,
                      cellBuilder: (_, row) => AppText.raw(row.currencyCode),
                    ),
                  ],
                  rows: result?.items ?? const <CostEntry>[],
                  rowId: (row) => row.variantId,
                  loading: state.isInitialLoading,
                  refreshing: state.isRefreshing,
                  errorKey: result == null ? state.failure?.messageKey : null,
                  onRetry: cubit.refresh,
                  sortKey: state.query.sort,
                  sortAscending: state.query.ascending,
                  onSort: (sort) => cubit.setSort(sort.key, sort.ascending),
                  page: state.query.page,
                  pageSize: state.query.pageSize,
                  totalCount: result?.totalCount ?? 0,
                  onPageChanged: cubit.setPage,
                ),
              ],
            ),
          );
        },
      );
}
