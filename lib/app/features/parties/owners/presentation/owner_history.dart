import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_reversal_dialog.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_pagination_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_rows.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';

class OwnerHistory extends StatelessWidget {
  const OwnerHistory({super.key, required this.state, required this.cubit});
  final OwnerDetailState state;
  final OwnerDetailCubit cubit;
  @override
  Widget build(BuildContext context) {
    final history = state.history;
    if (state.historyLoading) return const AppSkeleton.block();
    if (state.historyFailure case final failure?) {
      return Column(children: [
        InlineBanner(messageKey: failure.messageKey, variant: InlineBannerVariant.error),
        AppButton(CommonKeys.retry, onPressed: () => cubit.loadHistory(1)),
      ]);
    }
    if (history == null) return const AppText(OwnerKeys.unavailable);
    if (history.items.isEmpty) return const AppText(OwnerKeys.emptyHistory);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final item in history.items)
        AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (canReverseOwnerPayment(cubit.access, item))
            AppRowActions(primary: [
              AppRowAction(icon: AppIcons.restartAlt, labelKey: OwnerKeys.reverse, onPressed: () async {
                await showOwnerReversal(context, cubit.access, item);
                if (!cubit.isClosed) await cubit.loadHistory(history.currentPage);
              }),
            ]),
          AppDetailFields(fields: [
          AppDetailField(OwnerKeys.date, AppText.raw(DateOnly.format(context, item.date))),
          AppDetailField(PartyKeys.type, AppText(item.kind == OwnerMovementKind.withdrawal
            ? OwnerKeys.withdrawal : OwnerKeys.contribution)),
          AppDetailField(OwnerKeys.reason, ownerText(item.reason)),
          AppDetailField(PartyKeys.status, _status(item.status)),
          if (item.lines.isEmpty) const AppDetailField(OwnerKeys.amount, AppText(OwnerKeys.unavailable)),
          for (final line in item.lines) ...[
            AppDetailField(OwnerKeys.account, ownerText(line.account)),
            AppDetailField(OwnerKeys.amount, line.currency == null || line.places == null
              ? const AppText(OwnerKeys.unavailable)
              : AppBatchedMoneyText.resolved(money: line.money, currency: CurrencyDisplay(
                currencyId: line.money.currencyId, decimalPlaces: line.places!, label: line.currency,
              ), keepNative: true)),
          ],
        ]), ])),
      AppPaginationBar(page: history.currentPage, pageSize: OwnerDetailCubit.pageSize,
        totalCount: history.totalCount, shownCount: history.items.length,
        onPageChanged: cubit.loadHistory),
    ]);
  }

  Widget _status(String status) => switch (status) {
    'DRAFT' => const AppBadge(label: OwnerKeys.draft),
    'POSTED' => const AppBadge(label: OwnerKeys.posted, tone: AppBadgeTone.success),
    'REVERSED' => const AppBadge(label: OwnerKeys.reversed),
    'CANCELLED' => const AppBadge(label: OwnerKeys.cancelled),
    _ => const AppText(OwnerKeys.unavailable),
  };
}
