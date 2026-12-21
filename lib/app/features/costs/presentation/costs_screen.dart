import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cost_editor_dialog.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_routes.dart';

class CostsScreen extends StatelessWidget {
  const CostsScreen({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => sl<CostsListCubit>()..load()),
      BlocProvider(create: (_) => sl<CostsFormCubit>()..loadCurrencies()),
    ],
    child: const _CostsContent(),
  );
}

class _CostsContent extends StatefulWidget {
  const _CostsContent();
  @override
  State<_CostsContent> createState() => _CostsContentState();
}

class _CostsContentState extends State<_CostsContent> {
  late final TextEditingController _search;
  @override
  void initState() {
    super.initState();
    _search = TextEditingController();
  }
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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
          final currencies = context.watch<CostsFormCubit>().currencies;
          if (_search.text != state.query.search) _search.value = TextEditingValue(text: state.query.search, selection: TextSelection.collapsed(offset: state.query.search.length));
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
                AppTextField(
                  controller: _search,
                  labelKey: CostsKeys.searchHint,
                  onChanged: cubit.searchChanged,
                ),
                CoreEntityPickerField<int>.fromSource(
                  label: CostsKeys.currency.tr(context: context),
                  source: EntityPickerSource<int>(
                    options: [
                      for (final currency in currencies)
                        AppEntityOption<int>(
                          value: currency.id,
                          label: currency.label,
                          code: currency.code,
                        ),
                    ],
                  ),
                  selected: state.query.currencyId == null ? const [] : [state.query.currencyId!],
                  onChanged: (values) => cubit.setCurrency(values.isEmpty ? null : values.first),
                ),
                if (cubit.searchWasTruncated)
                  const InlineBanner(messageKey: CostsKeys.searchNarrow, variant: InlineBannerVariant.info),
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
                      labelKey: CostsKeys.variant,
                      cellBuilder: (_, row) => row.variantName == null || row.variantName!.isEmpty
                          ? const AppText(CommonKeys.noValue)
                          : AppText.raw(row.variantName!),
                    ),
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.averageCost,
                      numeric: true,
                      sortKey: 'average_cost',
                      cellBuilder: (_, row) => AppText.raw(
                        AmountFormatter.format(
                          Money.fromRaw(row.averageCost, row.currencyId).rounded(
                            MoneyRounding.fromCurrencyRow(
                              decimalPlaces: row.currencyDecimalPlaces,
                              roundingIncrement: row.currencyRoundingIncrement,
                              roundingMethod: row.currencyRoundingMethod,
                            ),
                          ),
                          currency: CurrencyDisplay(
                            currencyId: row.currencyId,
                            decimalPlaces: row.currencyDecimalPlaces,
                            roundingMethod: MoneyRoundingMethod.fromCode(row.currencyRoundingMethod),
                            label: row.currencyCode,
                          ),
                        ),
                      ),
                    ),
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.lastPurchaseCost,
                      numeric: true,
                      sortKey: 'last_purchase_cost',
                      cellBuilder: (_, row) =>
                          row.lastPurchaseCost == null
                              ? const AppText(CommonKeys.noValue)
                              : AppText.raw(
                                  AmountFormatter.format(
                                    Money.fromRaw(row.lastPurchaseCost!, row.currencyId).rounded(
                                      MoneyRounding.fromCurrencyRow(
                                        decimalPlaces: row.currencyDecimalPlaces,
                                        roundingIncrement: row.currencyRoundingIncrement,
                                        roundingMethod: row.currencyRoundingMethod,
                                      ),
                                    ),
                                    currency: CurrencyDisplay(
                                      currencyId: row.currencyId,
                                      decimalPlaces: row.currencyDecimalPlaces,
                                      roundingMethod: MoneyRoundingMethod.fromCode(row.currencyRoundingMethod),
                                      label: row.currencyCode,
                                    ),
                                  ),
                                ),
                    ),
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.editCost,
                      priority: DataTableColumnPriority.primary,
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
                    DataTableColumn<CostEntry>(
                      labelKey: CostsKeys.updatedAt,
                      cellBuilder: (_, row) => AppText.raw(
                        row.updatedAt?.toLocal().toString() ?? CommonKeys.noValue.tran,
                      ),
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
