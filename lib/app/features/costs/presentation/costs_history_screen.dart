import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import 'package:accounting_software/app/features/costs/domain/costs_history_query.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_history_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';

class CostsHistoryScreen extends StatelessWidget {
  const CostsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<CostsHistoryCubit>()..load(),
    child: const _CostsHistoryContent(),
  );
}

class _CostsHistoryContent extends StatelessWidget {
  const _CostsHistoryContent();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CostsHistoryCubit, PagedListState<CostAdjustment, CostsHistoryQuery>>(
        builder: (context, state) {
          if (!sl<AccessCubit>().can(Permissions.costs.view)) {
            return const AppPageBody(
              child: AppText(CostsKeys.viewDenied),
            );
          }
          final cubit = context.read<CostsHistoryCubit>();
          final result = state.result;
          return AppPageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppText(
                  CostsKeys.historyTitle,
                  type: AppTextType.titleLarge,
                ),
                CoreEntityPickerField<String>(
                  label: CostsKeys.targetType.tr(context: context),
                  options: [
                    AppEntityOption(value: 'VARIANT', label: CostsKeys.variantTarget.tr(context: context)),
                    AppEntityOption(value: 'PRODUCT', label: CostsKeys.productTarget.tr(context: context)),
                  ],
                  selected: state.query.targetType == null ? const [] : [state.query.targetType!],
                  onChanged: (values) => cubit.setTargetType(values.isEmpty ? null : values.first),
                ),
                AppDatePickerField(
                  label: CostsKeys.dateFrom,
                  value: state.query.from,
                  clearable: true,
                  onChanged: (value) => cubit.setDateRange(from: value, to: state.query.to),
                ),
                AppDatePickerField(
                  label: CostsKeys.dateTo,
                  value: state.query.to,
                  clearable: true,
                  onChanged: (value) => cubit.setDateRange(from: state.query.from, to: value),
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
                AppDataView<CostAdjustment>(
                  columns: [
                    DataTableColumn<CostAdjustment>(
                      labelKey: CostsKeys.date,
                      priority: DataTableColumnPriority.primary,
                      cellBuilder: (_, row) => AppText.raw(
                        row.createdAt?.toLocal().toString() ?? CommonKeys.noValue.tran,
                      ),
                    ),
                    DataTableColumn<CostAdjustment>(
                      labelKey: CostsKeys.targetType,
                      cellBuilder: (context, row) => AppText.raw(switch (row.targetType) { 'VARIANT' => CostsKeys.variantTarget.tr(context: context), 'PRODUCT' => CostsKeys.productTarget.tr(context: context), _ => CostsKeys.unknownTarget.tr(context: context) }),
                    ),
                    DataTableColumn<CostAdjustment>(
                      labelKey: CostsKeys.targetId,
                      cellBuilder: (_, row) => AppText.raw(row.targetName ?? '#${row.targetId}'),
                    ),
                    DataTableColumn<CostAdjustment>(
                      labelKey: CostsKeys.oldCost,
                      numeric: true,
                      cellBuilder: (_, row) => row.oldCostBase == null ? const AppText(CommonKeys.noValue) : AppText.raw(AmountFormatter.format(Money.fromRaw(row.oldCostBase!, 0).rounded(MoneyRounding.fromCurrencyRow(decimalPlaces: row.baseCurrencyDecimalPlaces, roundingIncrement: row.baseCurrencyRoundingIncrement, roundingMethod: row.baseCurrencyRoundingMethod)), currency: CurrencyDisplay(currencyId: 0, decimalPlaces: row.baseCurrencyDecimalPlaces))),
                    ),
                    DataTableColumn<CostAdjustment>(
                      labelKey: CostsKeys.newCost,
                      numeric: true,
                      cellBuilder: (_, row) => AppText.raw(AmountFormatter.format(Money.fromRaw(row.newCostBase, 0).rounded(MoneyRounding.fromCurrencyRow(decimalPlaces: row.baseCurrencyDecimalPlaces, roundingIncrement: row.baseCurrencyRoundingIncrement, roundingMethod: row.baseCurrencyRoundingMethod)), currency: CurrencyDisplay(currencyId: 0, decimalPlaces: row.baseCurrencyDecimalPlaces))),
                    ),
                    DataTableColumn<CostAdjustment>(
                      labelKey: CostsKeys.inputCost,
                      priority: DataTableColumnPriority.primary,
                      numeric: true,
                      cellBuilder: (_, row) => AppText.raw(AmountFormatter.format(Money.fromRaw(row.inputCost, row.inputCurrencyId).rounded(MoneyRounding.fromCurrencyRow(decimalPlaces: row.inputCurrencyDecimalPlaces, roundingIncrement: row.inputCurrencyRoundingIncrement, roundingMethod: row.inputCurrencyRoundingMethod)), currency: CurrencyDisplay(currencyId: row.inputCurrencyId, decimalPlaces: row.inputCurrencyDecimalPlaces, roundingMethod: MoneyRoundingMethod.fromCode(row.inputCurrencyRoundingMethod), label: row.inputCurrencyCode))),
                    ),
                    DataTableColumn<CostAdjustment>(
                      labelKey: CostsKeys.reason,
                      cellBuilder: (_, row) => AppText.raw(row.reason),
                    ),
                  ],
                  rows: result?.items ?? const <CostAdjustment>[],
                  rowId: (row) => row.id,
                  loading: state.isInitialLoading,
                  refreshing: state.isRefreshing,
                  errorKey: result == null ? state.failure?.messageKey : null,
                  onRetry: cubit.refresh,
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
