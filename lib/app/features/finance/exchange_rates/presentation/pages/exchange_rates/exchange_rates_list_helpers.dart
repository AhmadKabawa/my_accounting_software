import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rates_list_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_launcher.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

ExchangeRateSortField exchangeRateSortField(String key) =>
    key == 'rate' ? ExchangeRateSortField.rate : ExchangeRateSortField.rateDate;
AppKey exchangeRateSourceKey(String s) => switch (s) {
  'manual' => ExchangeRatesKeys.manual,
  'system' => ExchangeRatesKeys.system,
  'bank' => ExchangeRatesKeys.bank,
  'market' => ExchangeRatesKeys.market,
  _ => ExchangeRatesKeys.system,
};
AppBadgeTone exchangeRateSourceTone(String s) => switch (s) {
  'manual' => AppBadgeTone.info,
  'system' => AppBadgeTone.neutral,
  'bank' => AppBadgeTone.success,
  'market' => AppBadgeTone.warning,
  _ => AppBadgeTone.neutral,
};
String exchangeRateCurrencyLabel(
  CrudSlotContext<ExchangeRate, ExchangeRateListQuery, ExchangeRatesListCubit>
  slot,
  int id,
) => slot.context.read<CurrencyOptionsCubit>().state.byId(id)?.code ?? '…';
Widget exchangeRateCreatedBy(BuildContext context, ExchangeRate r) {
  final id = r.createdBy;
  if (id == null || id.isEmpty) return const AppText(CommonKeys.noValue);
  return AppText.raw(id.length > 8 ? id.substring(0, 8) : id);
}

Future<void> openSimilarExchangeRate(BuildContext context, ExchangeRate rate) async {
  final saved = await showExchangeRateEditor(
    context,
    seed: rate,
    duplicate: true,
  );
  if (!context.mounted || saved == null) return;
  await context.read<ExchangeRatesListCubit>().onSaved();
  await context.read<LatestRatesCubit>().load();
}

List<AppRowAction> exchangeRateExtraRowActions(BuildContext context, ExchangeRate r) {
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
                      openSimilarExchangeRate(context, r);
                    }
                  : null,
              disabledReasonKey: !allowedSimilar
                  ? (r.source == 'manual'
                        ? ExchangeRatesKeys.manualPermission
                        : ExchangeRatesKeys.managePermission)
                  : ExchangeRatesKeys.activeCurrencies,
            ),
          ];
}
