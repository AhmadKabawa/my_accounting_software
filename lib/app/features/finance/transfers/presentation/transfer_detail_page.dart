import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_reverse_dialog.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_failure.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_detail_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_editor_screen.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_rows.dart';

class TransferDetailPage extends StatelessWidget {
  const TransferDetailPage({super.key});
  @override
  Widget build(BuildContext context) => BlocBuilder<TransferDetailCubit, TransferDetailState>(
    builder: (context, state) {
      context.watch<AccessCubit>();
      final cubit = context.read<TransferDetailCubit>();
      final row = state.transfer;
      return DetailPageTemplate(titleKey: MoneyTransferKeys.detail,
        breadcrumb: TransferBreadcrumb(id: cubit.id),
        state: state.loading ? AppPageState.loading : state.failure != null
          ? AppPageState.error : row == null ? AppPageState.empty : AppPageState.content,
        errorKey: state.failure?.messageKey, onRetry: cubit.load,
        summary: state.blocked ? const InlineBanner(messageKey: MoneyTransferKeys.pending, variant: InlineBannerVariant.warning) : null,
        detailHeader: row == null ? null : AppDetailHeader(
          titleKey: MoneyTransferKeys.title,
          identity: AppText.raw(row.id.toString()), status: transferStatus(row),
          amount: AppDetailFields(fields: [
            AppDetailField(MoneyTransferKeys.sent, transferAmount(row.from)),
            AppDetailField(MoneyTransferKeys.received, transferAmount(row.to)),
          ]),
          actions: [
            if (cubit.canManage) ...[
              AppButton(MoneyTransferKeys.post, icon: AppIcons.check, isLoading: state.busy,
                onPressed: cubit.canPost ? () => _post(context, cubit, row) : null),
              if (cubit.canCancel)
                AppButton(MoneyTransferKeys.cancelDraft, variant: AppButtonVariant.outlined,
                  onPressed: () => _cancel(context, cubit, row)),
              AppButton(MoneyTransferKeys.edit, variant: AppButtonVariant.outlined,
                icon: AppIcons.edit, onPressed: cubit.canPost ? () async {
                  await showTransferEditor(context, cubit.repository, cubit.access, original: row);
                  if (!cubit.isClosed) await cubit.load();
                } : null),
            ],
            if (cubit.canReverse)
              AppButton(
                MoneyTransferKeys.reverse,
                variant: AppButtonVariant.danger,
                onPressed: () => showTransferReversal(context, cubit),
              ),
            if (state.blocked) AppButton(CommonKeys.retry, onPressed: cubit.load),
          ],
        ),
        sections: row == null ? [] : [
          AppPageSection(children: [
            AppDetailFields(fields: [
              AppDetailField(MoneyTransferKeys.from, transferText(row.from.account?.name)),
              AppDetailField(MoneyTransferKeys.to, transferText(row.to.account?.name)),
              if (row.exchangeRate != null)
                AppDetailField(MoneyTransferKeys.rate, transferText(row.exchangeRate?.toString())),
              AppDetailField(MoneyTransferKeys.date, AppText.raw(DateOnly.format(context, row.date))),
              AppDetailField(MoneyTransferKeys.party, transferText(row.partyName)),
              AppDetailField(MoneyTransferKeys.notes, transferText(row.notes)),
              if (row.reversalOfId case final original?)
                AppDetailField(MoneyTransferKeys.original, AppButton(MoneyTransferKeys.original,
                  variant: AppButtonVariant.outlined, onPressed: () => _open(context, original))),
              if (state.reversal case final reversal?)
                AppDetailField(MoneyTransferKeys.reversal, AppButton(MoneyTransferKeys.reversal,
                  variant: AppButtonVariant.outlined, onPressed: () => _open(context, reversal.id))),
            ]),
          ]),
        ],
      );
    },
  );

  void _open(BuildContext context, int id) => context.pushNamed(
    FinanceRoutes.transferDetail.name, pathParameters: {'id': id.toString()},
  );

  Future<void> _cancel(BuildContext context, TransferDetailCubit cubit, MoneyTransfer row) async {
    final confirmed = await showConfirmDialog(context, titleKey: MoneyTransferKeys.cancelDraft,
      messageKey: MoneyTransferKeys.confirmCancel, severity: ConfirmDialogSeverity.warning);
    if (!context.mounted || !confirmed || cubit.isClosed) return;
    final result = await cubit.cancel(row);
    if (!context.mounted) return;
    result.fold(
      (failure) => MessageViewWidgets.showMessage(context, type: MessageType.error, messageKey: failure.messageKey),
      (_) => MessageViewWidgets.showMessage(context, type: MessageType.success, messageKey: MoneyTransferKeys.cancelledDraft),
    );
  }

  Future<void> _post(BuildContext context, TransferDetailCubit cubit, MoneyTransfer row) async {
    final from = row.from.account, to = row.to.account;
    if (!cubit.canPost || from == null || to == null || row.from.money == null || row.to.money == null) return;
    final confirmed = await showConfirmDialog(context, titleKey: MoneyTransferKeys.post,
      messageKey: MoneyTransferKeys.confirmPost, severity: ConfirmDialogSeverity.warning,
      messageArgs: {
        'sent': AmountFormatter.format(row.from.money!, currency: transferCurrency(from)),
        'received': AmountFormatter.format(row.to.money!, currency: transferCurrency(to)),
        'from': from.name, 'to': to.name,
      });
    if (!context.mounted || !confirmed || cubit.isClosed) return;
    final response = await cubit.post();
    if (!context.mounted) return;
    response.fold(
      (failure) => MessageViewWidgets.showMessage(context, type: MessageType.error,
        messageKey: failure is TransferWritePending ? MoneyTransferKeys.pending : failure.messageKey),
      (receipt) => MessageViewWidgets.showMessage(context, type: MessageType.success,
        messageKey: receipt.fxDifferenceBase == null ? MoneyTransferKeys.fxUnavailable : MoneyTransferKeys.fxResult,
        messageArgs: {'amount': receipt.fxDifferenceBase?.toString() ?? ''}),
    );
  }
}
