import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_detail_fields.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../domain/ledger_failure_keys.dart';
import '../../domain/ledger_models.dart';
import '../localization/ledger_keys.dart';
import 'ledger_access.dart';
import 'ledger_detail_cubit.dart';
import 'ledger_list_cubit.dart';
import 'ledger_widgets.dart';

Future<void> showPeriodDetail(BuildContext context, PeriodListCubit list, int id) async {
  final router = GoRouter.of(context);
  final journal = await showTransactionDialog<bool>(context, (_) => BlocProvider(
    create: (_) => PeriodDetailCubit(list.repository, list.access, id)..load(),
    child: const _PeriodDetailDialog(),
  ));
  if (journal == true && context.mounted) router.push('/accounting/journal?period=$id');
}

class _PeriodDetailDialog extends StatelessWidget {
  const _PeriodDetailDialog();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PeriodDetailCubit>();
    return BlocConsumer<AccessCubit, AccessState>(
      bloc: cubit.access, listener: (_, _) => cubit.accessChanged(),
      builder: (context, access) => BlocBuilder<PeriodDetailCubit, LedgerDetailState<PeriodDetailData>>(
        builder: (context, state) => EntityEditor(config: EntityEditorConfig(
          titleKey: LedgerKeys.periodDetail,
          saveLabelKey: LedgerKeys.done,
          requireDirtyToSave: false,
          isDirty: () => false,
          onSave: () async => const EntityEditorSuccess(false),
          builder: (context, _) => switch (
            access.status == AccessStatus.loading
                ? const LedgerLoading<PeriodDetailData>()
                : LedgerAccess.readScope(access, LedgerAccess.periodRead) == null
                    ? const LedgerFailed<PeriodDetailData>(PermissionFailure())
                    : state
          ) {
            LedgerLoading() => const AppSkeleton.card(),
            LedgerFailed(:final failure) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.sm,
              children: [
                InlineBanner(messageKey: failure.messageKey, variant: InlineBannerVariant.error),
                AppButton(LedgerKeys.retry, onPressed: cubit.load),
              ],
            ),
            LedgerReady(:final data) => _PeriodContent(data: data, cubit: cubit),
          },
        )),
      ),
    );
  }
}

class _PeriodContent extends StatelessWidget {
  const _PeriodContent({required this.data, required this.cubit});
  final PeriodDetailData data;
  final PeriodDetailCubit cubit;

  Future<void> _change(BuildContext context, PeriodStatus target) async {
    final locking = target == PeriodStatus.locked;
    final closing = target == PeriodStatus.closed;
    await showConfirmDialog(context,
      titleKey: locking ? LedgerKeys.lockPeriod : closing ? LedgerKeys.closePeriod : LedgerKeys.reopenPeriod,
      messageKey: locking ? LedgerKeys.lockWarning : closing
        ? (data.counts.draft ?? 0) > 0 ? LedgerKeys.closeWarning : LedgerKeys.closeConfirm
        : LedgerKeys.reopenConfirm,
      targetName: data.period.label, requireTypedName: locking,
      severity: locking ? ConfirmDialogSeverity.critical : ConfirmDialogSeverity.warning,
      onConfirm: () async => (await cubit.transition(data.period, target)).fold((f) => f.messageKey, (_) => null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final period = data.period;
    final canClose = cubit.canClose(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        AppText.raw(period.label, type: AppTextType.titleLarge),
        ledgerStatus(period.status.name.toUpperCase()),
        AppDetailFields(fields: [
          AppDetailField(LedgerKeys.start, AppDateText(value: period.start, dateOnly: true)),
          AppDetailField(LedgerKeys.end, AppDateText(value: period.end, dateOnly: true)),
          AppDetailField(LedgerKeys.closer, ledgerText(period.closedByName)),
          AppDetailField(LedgerKeys.closedAt, AppDateText(value: period.closedAt)),
          AppDetailField(LedgerKeys.draft, ledgerText(data.counts.draft?.toString())),
          AppDetailField(LedgerKeys.posted, ledgerText(data.counts.posted?.toString())),
          AppDetailField(LedgerKeys.reversed, ledgerText(data.counts.reversed?.toString())),
        ]),
        if (cubit.access.can(LedgerAccess.journalRead))
          AppButton(LedgerKeys.viewJournal, variant: AppButtonVariant.outlined,
            onPressed: () => Navigator.pop(context, true)),
        if (cubit.canChange) ...[
          if (period.status == PeriodStatus.locked) ...[
            const InlineBanner(messageKey: LedgerKeys.lockedReason),
            const AppButton(LedgerKeys.reopenPeriod, onPressed: null, variant: AppButtonVariant.outlined),
            const AppButton(LedgerKeys.lockPeriod, onPressed: null, variant: AppButtonVariant.outlined),
          ] else ...[
            if (period.status == PeriodStatus.open && !canClose)
              const InlineBanner(messageKey: LedgerFailureKeys.scope),
            AppButton(period.status == PeriodStatus.open ? LedgerKeys.closePeriod : LedgerKeys.reopenPeriod,
              variant: AppButtonVariant.outlined,
              onPressed: period.status == PeriodStatus.open && !canClose ? null :
                () => _change(context, period.status == PeriodStatus.open ? PeriodStatus.closed : PeriodStatus.open)),
            if (period.status == PeriodStatus.open) const InlineBanner(messageKey: LedgerKeys.closeBeforeLock),
            AppButton(LedgerKeys.lockPeriod, variant: AppButtonVariant.outlined,
              onPressed: period.status == PeriodStatus.closed ? () => _change(context, PeriodStatus.locked) : null),
          ],
        ],
      ],
    );
  }
}
