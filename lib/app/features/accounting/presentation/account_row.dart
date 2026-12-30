import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';
import '../domain/account_tree.dart';
import '../domain/accounting_failure_keys.dart';
import '../domain/accounting_models.dart';
import 'account_editor.dart';
import 'accounting_cubit.dart';
import 'localization/accounting_keys.dart';

class AccountRow extends StatelessWidget {
  const AccountRow({
    super.key,
    required this.account, required this.snapshot, required this.cubit,
    required this.path, required this.depth, required this.expanded, this.onToggle,
  });
  final GlAccount account;
  final AccountingSnapshot snapshot;
  final AccountingCubit cubit;
  final List<String> path;
  final int depth;
  final bool expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final dataFailure = snapshot.accountsFailure;
    final statusFailure = dataFailure ?? (account.active ? snapshot.mappingsFailure : null);
    final problem = account.active ? AccountTree(snapshot.accounts).deactivateProblem(
      account, snapshot, completeMovementScope: cubit.completeMovementScope,
    ) : null;
    final balance = snapshot.balances[account.id];
    final currency = snapshot.baseCurrency;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: context.ui.spacing.sm * depth.clamp(0, 3),
        bottom: context.ui.spacing.xs,
      ),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              if (onToggle != null)
                AppIconButton(
                  expanded ? AppIcons.collapse : AppIcons.expand,
                  tooltipKey: expanded ? AccountingKeys.collapseRow : AccountingKeys.expandRow,
                  onPressed: onToggle,
                ),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(account.code, type: AppTextType.labelMedium),
                  AppText.raw(account.name, type: AppTextType.titleSmall),
                ],
              )),
              if (cubit.canManage)
                AppRowActions(singleOrMenu: true, primary: [
                  AppRowAction(icon: AppIcons.add, labelKey: AccountingKeys.addChild,
                    onPressed: dataFailure == null && !account.postable && account.active ? () => showAccountEditor(context, cubit, snapshot, parent: account) : null,
                    disabledReasonKey: AccountingKeys.childBlocked),
                  AppRowAction(icon: AppIcons.edit, labelKey: AccountingKeys.edit,
                    disabledReasonKey: dataFailure?.messageKey,
                    onPressed: dataFailure == null ? () => showAccountEditor(context, cubit, snapshot, original: account) : null),
                  AppRowAction(icon: account.active ? AppIcons.block : AppIcons.restore,
                    labelKey: account.active ? AccountingKeys.deactivate : AccountingKeys.activate,
                    disabledReasonKey: statusFailure?.messageKey ?? (problem == null ? null : AccountingFailureKeys.values.byName(problem.name)),
                    onPressed: problem != null || statusFailure != null ? null : () => _status(context)),
                ]),
            ]),
            if (path.isNotEmpty)
              AppText.raw(path.length <= 3 ? path.join(' / ') : '… / ${path.skip(path.length - 3).join(' / ')}', type: AppTextType.labelSmall)
            else if (account.parentId != null)
              const AppText(AccountingKeys.parentUnavailable, type: AppTextType.labelSmall),
            context.ui.spacing.gap(AppSpacing.xs),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              children: [
                AppBadge(label: AccountingKeys.values.byName(account.type.name)),
                AppText(AccountingKeys.values.byName(account.normalBalance.name)),
                AppBadge(label: account.postable ? AccountingKeys.postable : AccountingKeys.aggregate),
                AppBadge(label: account.active ? AccountingKeys.active : AccountingKeys.inactive),
              ],
            ),
            context.ui.spacing.gap(AppSpacing.xs),
            const AppText(AccountingKeys.balance, type: AppTextType.labelSmall),
            if (!account.postable)
              const AppText(AccountingKeys.aggregateBalance)
            else if (balance == null || currency == null)
              const AppText(AccountingKeys.unavailable)
            else
              AppBatchedMoneyText.resolved(
                money: Money(balance.balance, currency.currencyId),
                currency: currency,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _status(BuildContext context) async {
    await showConfirmDialog(
      context,
      titleKey: account.active ? AccountingKeys.deactivate : AccountingKeys.activate,
      messageKey: AccountingKeys.confirmStatus,
      severity: ConfirmDialogSeverity.warning,
      onConfirm: () async => (await cubit.save(
        AccountDraft(parentId: account.parentId, code: account.code, name: account.name,
          type: account.type, normalBalance: account.normalBalance,
          postable: account.postable, active: !account.active),
        original: account,
      )).fold((failure) => failure.messageKey, (_) => null),
    );
  }
}
