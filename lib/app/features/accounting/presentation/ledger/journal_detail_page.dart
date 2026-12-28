import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../domain/ledger_failure_keys.dart';
import '../../domain/ledger_models.dart';
import '../localization/ledger_keys.dart';
import 'ledger_access.dart';
import 'ledger_detail_cubit.dart';
import 'ledger_editors.dart';
import 'ledger_widgets.dart';

class JournalDetailPage extends StatelessWidget {
  const JournalDetailPage({super.key, required this.createCubit});
  final JournalDetailCubit Function() createCubit;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit()..load(),
    child: BlocConsumer<AccessCubit, AccessState>(
      listener: (context, _) => context.read<JournalDetailCubit>().accessChanged(),
      builder: (context, access) => BlocBuilder<JournalDetailCubit, LedgerDetailState<JournalDetail>>(
        builder: (context, state) {
          final cubit = context.read<JournalDetailCubit>();
          final breadcrumb = ledgerBreadcrumb(context, LedgerKeys.journal, detail: true);
          final visibleState = access.status == AccessStatus.loading
              ? const LedgerLoading<JournalDetail>()
              : LedgerAccess.readScope(access, LedgerAccess.journalRead) == null
                  ? const LedgerFailed<JournalDetail>(PermissionFailure())
                  : state;
          return switch (visibleState) {
            LedgerLoading() => DetailPageTemplate(titleKey: LedgerKeys.detail,
              sections: const [], state: AppPageState.loading, breadcrumb: breadcrumb),
            LedgerFailed(:final failure) => DetailPageTemplate(
              titleKey: LedgerKeys.detail, sections: const [], breadcrumb: breadcrumb,
              state: failure is NotFoundFailure ? AppPageState.empty : AppPageState.error,
              emptyState: AppText(failure.messageKey), errorKey: failure.messageKey,
              onRetry: cubit.load,
            ),
            LedgerReady(:final data) => _JournalContent(data: data, cubit: cubit, breadcrumb: breadcrumb),
          };
        },
      ),
    ),
  );
}

class _JournalContent extends StatelessWidget {
  const _JournalContent({required this.data, required this.cubit, required this.breadcrumb});
  final JournalDetail data;
  final JournalDetailCubit cubit;
  final Widget breadcrumb;

  @override
  Widget build(BuildContext context) {
    final entry = data.entry;
    final source = LedgerAccess.sourcePath(cubit.access, entry);
    final blocked = cubit.block(entry);
    final AppKey? reason = switch (blocked) {
      ReversalBlock.status => LedgerKeys.blockedStatus,
      ReversalBlock.reversal => LedgerKeys.blockedReversal,
      ReversalBlock.source => LedgerKeys.blockedSource,
      ReversalBlock.branch => LedgerKeys.blockedBranch,
      ReversalBlock.ambiguous => LedgerFailureKeys.ambiguous,
      null => null,
    };
    return DetailPageTemplate(
      titleKey: LedgerKeys.detail, breadcrumb: breadcrumb,
      detailHeader: AppDetailHeader(
        titleKey: LedgerKeys.detail, identity: AppText.raw(entry.number),
        status: ledgerStatus(entry.status.name.toUpperCase()),
        actions: [
          if (cubit.canPost) AppButton(LedgerKeys.reverse,
            onPressed: reason != null ? null : () => showReverseEditor(context, cubit)),
        ],
      ),
      summary: cubit.canPost && reason != null ? InlineBanner(messageKey: reason) : null,
      sections: [
        AppPageSection(children: [
          AppDetailFields(fields: [
            AppDetailField(LedgerKeys.date, AppDateText(value: entry.date, dateOnly: true)),
            AppDetailField(LedgerKeys.description, ledgerText(entry.description)),
            AppDetailField(LedgerKeys.period, ledgerText(entry.periodName)),
            AppDetailField(LedgerKeys.branch, entry.branchId == null ? const AppText(LedgerKeys.global) : ledgerText(entry.branchName)),
            AppDetailField(LedgerKeys.source, source == null
              ? ledgerText(sourceLabel(context, entry.sourceType))
              : AppButton.raw(sourceLabel(context, entry.sourceType), variant: AppButtonVariant.outlined,
                  onPressed: () => context.push(source))),
            if (entry.reversalOfId != null) AppDetailField(LedgerKeys.original,
              _related(context, data.original)),
            if (data.reversal != null || entry.status == JournalStatus.reversed) AppDetailField(LedgerKeys.reversal,
              _related(context, data.reversal)),
          ]),
        ]),
        AppPageSection(titleKey: LedgerKeys.total, children: [
          AppDetailFields(fields: [
            AppDetailField(LedgerKeys.debitBase, _money(data.totalDebit, data.lines.isEmpty ? null : data.baseCurrency)),
            AppDetailField(LedgerKeys.creditBase, _money(data.totalCredit, data.lines.isEmpty ? null : data.baseCurrency)),
          ]),
        ]),
        AppPageSection(titleKey: LedgerKeys.lines, children: [
          if (data.lines.isEmpty) const AppText(LedgerKeys.emptyDescription),
          for (final line in data.lines) _LineCard(line: line, base: data.baseCurrency),
        ]),
      ],
    );
  }

  Widget _related(BuildContext context, JournalEntry? item) => item == null
      ? const AppText(LedgerKeys.restricted)
      : AppButton.raw(item.number, variant: AppButtonVariant.outlined,
          onPressed: () => context.push('/accounting/journal/${item.id}'));
}

Widget _money(Decimal amount, CurrencyDisplay? currency) => currency == null
    ? const AppText(LedgerKeys.restricted)
    : AppBatchedMoneyText.resolved(money: Money(amount, currency.currencyId), currency: currency);

class _LineCard extends StatelessWidget {
  const _LineCard({required this.line, required this.base});
  final JournalLine line;
  final CurrencyDisplay? base;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        if (line.accountCode == null || line.accountName == null)
          const AppText(LedgerKeys.restricted)
        else AppText.raw('${line.accountCode} · ${line.accountName}', type: AppTextType.titleMedium),
        AppDetailFields(fields: [
          AppDetailField(LedgerKeys.party, ledgerText(line.partyName)),
          AppDetailField(LedgerKeys.debit, _money(line.debit, line.currency)),
          AppDetailField(LedgerKeys.credit, _money(line.credit, line.currency)),
          AppDetailField(LedgerKeys.currency, ledgerText(line.currency?.label)),
          AppDetailField(LedgerKeys.rate, AppText.raw(line.rate.toString())),
          AppDetailField(LedgerKeys.debitBase, _money(line.debitBase, base)),
          AppDetailField(LedgerKeys.creditBase, _money(line.creditBase, base)),
        ]),
      ],
    ),
  );
}
