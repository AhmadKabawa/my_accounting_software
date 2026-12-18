import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rates_list_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_launcher.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/exchange_rate_card.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/exchange_rate_created_by.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/exchange_rate_equation.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/currency_codes_builder.dart';

Widget exchangeRatesDataSection(
  CrudDataContext<
    ExchangeRate,
    ExchangeRateListQuery,
    ExchangeRatesListCubit
  > data, {
  required CrudLabels labels,
}) =>
    CrudDataSection<
        ExchangeRate,
        ExchangeRateListQuery,
        ExchangeRatesListCubit
      >(
        data: data,
        labels: labels,
        icon: AppIcons.trendUp,
        emptyTitleKey: ExchangeRatesKeys.empty,
        emptyDescriptionKey: ExchangeRatesKeys.emptyDescription,
        noResultsTitleKey: ExchangeRatesKeys.noResults,
        noResultsDescriptionKey: ExchangeRatesKeys.noResultsDescription,
        columns: [
          DataTableColumn(
            labelKey: ExchangeRatesKeys.from,
            priority: DataTableColumnPriority.primary,
            cellBuilder: (ctx, r) => CurrencyCodesBuilder(
              builder: (_, code) => AppText.raw(code(r.fromCurrencyId)),
            ),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.to,
            priority: DataTableColumnPriority.primary,
            cellBuilder: (ctx, r) => CurrencyCodesBuilder(
              builder: (_, code) => AppText.raw(code(r.toCurrencyId)),
            ),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.rate,
            sortKey: 'rate',
            numeric: true,
            cellBuilder: (ctx, r) => Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                AppText.raw(r.rate),
                CurrencyCodesBuilder(
                  builder: (_, code) => ExchangeRateEquation(
                    from: code(r.fromCurrencyId),
                    rate: r.rate,
                    to: code(r.toCurrencyId),
                  ),
                ),
              ],
            ),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.date,
            sortKey: 'rateDate',
            cellBuilder: (ctx, r) =>
                AppDateText(value: r.rateDate, dateOnly: true),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.source,
            cellBuilder: (ctx, r) => AppBadge(
              label: _sourceKey(r.source),
              tone: _sourceTone(r.source),
            ),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.approved,
            cellBuilder: (ctx, r) => AppBadge(
              label: r.isApproved
                  ? ExchangeRatesKeys.approved
                  : ExchangeRatesKeys.pending,
              tone: r.isApproved ? AppBadgeTone.success : AppBadgeTone.warning,
            ),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.note,
            cellBuilder: (ctx, r) => r.note == null || r.note!.isEmpty
                ? const AppText(CommonKeys.noValue)
                : AppText.raw(r.note!, maxLines: 2),
          ),
          DataTableColumn(
            labelKey: ExchangeRatesKeys.createdBy,
            cellBuilder: (ctx, r) => ExchangeRateCreatedBy(r),
          ),
        ],
        extraRowActions: (context, r) {
          final cubit = context.read<ExchangeRatesListCubit>();
          final access = context.read<AccessCubit>();
          final canManage = access.can(Permissions.fxRates.manage);
          final canManual = access.can(Permissions.fxRates.manual);
          if (!canManage && !canManual) return const [];
          final options = context.read<CurrencyOptionsCubit>().state;
          final from = options.byId(r.fromCurrencyId),
              to = options.byId(r.toCurrencyId);
          final allowedSimilar = r.source == 'manual' ? canManual : canManage;
          final canCopy =
              allowedSimilar && from?.isActive == true && to?.isActive == true;
          return [
            if (!r.isApproved)
              AppRowAction(
                icon: AppIcons.check,
                labelKey: ExchangeRatesKeys.approve,
                onPressed: canManage
                    ? () async {
                        final confirmed = await showConfirmDialog(
                          context,
                          titleKey: ExchangeRatesKeys.approveTitle,
                          messageKey: ExchangeRatesKeys.approveMessage,
                        );
                        if (!confirmed || !context.mounted) return;
                        await cubit.approve(r);
                      }
                    : null,
                disabledReasonKey: ExchangeRatesKeys.managePermission,
              ),
            if (r.isApproved)
              AppRowAction(
                icon: AppIcons.block,
                labelKey: ExchangeRatesKeys.stop,
                onPressed: canManage
                    ? () async {
                        final confirmed = await showConfirmDialog(
                          context,
                          titleKey: ExchangeRatesKeys.stopTitle,
                          messageKey: ExchangeRatesKeys.stopMessage,
                        );
                        if (!confirmed || !context.mounted) return;
                        await cubit.stop(r);
                      }
                    : null,
                disabledReasonKey: ExchangeRatesKeys.managePermission,
              ),
            AppRowAction(
              icon: AppIcons.copy,
              labelKey: ExchangeRatesKeys.similar,
              onPressed: canCopy
                  ? () {
                      _openSimilarRate(context, r);
                    }
                  : null,
              disabledReasonKey: !allowedSimilar
                  ? (r.source == 'manual'
                        ? ExchangeRatesKeys.manualPermission
                        : ExchangeRatesKeys.managePermission)
                  : ExchangeRatesKeys.activeCurrencies,
            ),
          ];
        },
        cardBuilder: (ctx, r) => ExchangeRateCard(r),
      );

AppBadgeTone _sourceTone(String source) => switch (source) {
  'manual' => AppBadgeTone.info,
  'system' => AppBadgeTone.neutral,
  'bank' => AppBadgeTone.success,
  'market' => AppBadgeTone.warning,
  _ => AppBadgeTone.neutral,
};

AppKey _sourceKey(String source) => switch (source) {
  'manual' => ExchangeRatesKeys.manual,
  'system' => ExchangeRatesKeys.system,
  'bank' => ExchangeRatesKeys.bank,
  'market' => ExchangeRatesKeys.market,
  _ => ExchangeRatesKeys.system,
};

Future<void> _openSimilarRate(BuildContext context, ExchangeRate rate) async {
  final saved = await showExchangeRateEditor(
    context,
    seed: rate,
    duplicate: true,
  );
  if (!context.mounted || saved == null) return;
  await context.read<ExchangeRatesListCubit>().onSaved();
  await context.read<LatestRatesCubit>().load();
}
