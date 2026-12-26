import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/party_statement.dart';
import 'statement_keys.dart';
import 'statement_list_cubit.dart';

Widget statementAmount(
  Money value,
  StatementCurrency currency, {
  bool balance = false,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    AppBatchedMoneyText.resolved(
      money: balance ? value.abs() : value,
      currency: currency.display,
    ),
    if (balance)
      AppText(
        value.isPositive
            ? StatementKeys.owedBy
            : value.isNegative
            ? StatementKeys.owedTo
            : StatementKeys.settled,
      ),
  ],
);

Widget statementTotals(BuildContext context, StatementListCubit cubit) {
  final total = cubit.hasCurrentData ? cubit.totals : null;
  if (total == null) return const SizedBox.shrink();
  Widget card(AppKey label, Money? value, {bool balance = false}) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(label),
        if (value == null)
          const AppText(StatementKeys.unavailable)
        else
          statementAmount(value, cubit.currency, balance: balance),
      ],
    ),
  );
  return AppMoneyDisplayBatch(
    amounts: const [],
    kind: AppMoneyBatchKind.book,
    child: Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.sm,
      children: [
        card(StatementKeys.opening, total.opening, balance: true),
        card(StatementKeys.totalDebit, total.debit),
        card(StatementKeys.totalCredit, total.credit),
        card(StatementKeys.closing, total.closing, balance: true),
        card(StatementKeys.advanceBalance, cubit.advanceBalance),
      ],
    ),
  );
}
