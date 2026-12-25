import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/revaluation/data/revaluation_remote.dart';
import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_cubit.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_keys.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

class RevaluationPage extends StatelessWidget {
  const RevaluationPage({super.key, required this.remote});
  static const read = Permission('accounting.view|accounting.post');
  static const manage = Permission('accounting.post');
  final RevaluationRemote remote;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    if (!access.can(read)) {
      return FinanceAccessPage(titleKey: RevaluationKeys.title, access: access);
    }
    final branch = access.state.selectedBranchId;
    if (branch == null) {
      return const FinanceStatusPage(
        titleKey: RevaluationKeys.title,
        messageKey: RevaluationKeys.selectBranch,
      );
    }
    return BlocProvider(
      key: ValueKey(branch),
      create: (_) => RevaluationEditorCubit(remote, branch)..read(null),
      child: _RevaluationContent(canManage: access.canOperate(manage)),
    );
  }
}

class _RevaluationContent extends StatelessWidget {
  const _RevaluationContent({required this.canManage});
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RevaluationEditorCubit>();
    return BlocBuilder<RevaluationEditorCubit, RevaluationState>(
      builder: (context, state) {
        final data = state.data;
        final error = state.error;
        if (error != null) {
          return FinanceStatusPage(
            titleKey: RevaluationKeys.title,
            messageKey: error,
            onRetry: () => cubit.read(state.period),
          );
        }
        if (data == null) {
          return const FinanceStatusPage(
            titleKey: RevaluationKeys.title,
            loading: true,
          );
        }
        final period = data.periods
            .where((item) => item.id == state.period)
            .firstOrNull;
        final draft = data.draft;
        return AppPageBody(
          child: FormSection(
            children: [
              AppPageHeader(
                titleKey: RevaluationKeys.title,
                breadcrumb: AppButton(
                  NavKeys.finance,
                  onPressed: () => context.go(FinanceRoutes.overview.path),
                ),
              ),
              CoreEntityPickerField<int>(
                label: RevaluationKeys.period.tr(context: context),
                options: [
                  for (final item in data.periods)
                    AppEntityOption(
                      value: item.id,
                      label: item.label,
                      subtitle: MaterialLocalizations.of(
                        context,
                      ).formatMediumDate(item.end),
                    ),
                ],
                selected: period == null ? const [] : [period.id],
                onChanged: (values) => cubit.read(values.firstOrNull),
              ),
              if (period == null)
                const AppText(RevaluationKeys.selectPeriod)
              else ...[
                if (draft == null)
                  const AppText(RevaluationKeys.noDraft)
                else
                  _RevaluationDraftSection(data: data, draft: draft),
                if (canManage && period.canDraft && draft?.journal == null)
                  AppButton(
                    RevaluationKeys.draftAction,
                    onPressed: () => _run(
                      context,
                      RevaluationAction.draft,
                      period.id,
                      RevaluationKeys.draftAction,
                      RevaluationKeys.description,
                    ),
                  ),
                if (canManage &&
                    period.canDraft &&
                    draft != null &&
                    draft.journal == null &&
                    draft.positions.any(
                      (position) => !position.adjustment.isZero,
                    ))
                  AppButton(
                    RevaluationKeys.postAction,
                    onPressed: () => _run(
                      context,
                      RevaluationAction.post,
                      period.id,
                      RevaluationKeys.postAction,
                      RevaluationKeys.confirmPost,
                    ),
                  ),
                if (canManage &&
                    period.canReverse &&
                    draft?.journal != null &&
                    draft?.reversal == null)
                  AppButton(
                    RevaluationKeys.reverseAction,
                    onPressed: () => _run(
                      context,
                      RevaluationAction.reverse,
                      period.id,
                      RevaluationKeys.reverseAction,
                      RevaluationKeys.confirmReverse,
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _run(
    BuildContext context,
    RevaluationAction action,
    int period,
    RevaluationKeys title,
    RevaluationKeys message,
  ) async {
    final cubit = context.read<RevaluationEditorCubit>();
    if (await showConfirmDialog(
          context,
          titleKey: title,
          messageKey: message,
          severity: ConfirmDialogSeverity.warning,
          onConfirm: () => cubit.run(action, period),
        ) &&
        !cubit.isClosed) {
      await cubit.read(period);
    }
  }
}

class _RevaluationDraftSection extends StatelessWidget {
  const _RevaluationDraftSection({required this.data, required this.draft});
  final RevaluationData data;
  final RevaluationDraft draft;

  @override
  Widget build(BuildContext context) => AppCard(
    child: FormSection(
      title: draft.reversal != null
          ? RevaluationKeys.reversed
          : draft.journal != null
          ? RevaluationKeys.posted
          : RevaluationKeys.draft,
      children: [
        AppDateText(value: draft.date, dateOnly: true),
        if (draft.positions.isEmpty) const AppText(RevaluationKeys.noPositions),
        for (final position in draft.positions)
          FormSection(
            children: [
              AppText.raw(position.account, type: AppTextType.titleSmall),
              if (position.party case final party?) AppText.raw(party),
              const AppText(RevaluationKeys.native),
              AppMoneyText(
                money: position.native,
                currency: data.currencies[position.native.currencyId]!,
              ),
              const AppText(RevaluationKeys.carrying),
              AppMoneyText(
                money: position.carrying,
                currency: data.currencies[position.carrying.currencyId]!,
              ),
              const AppText(RevaluationKeys.adjustment),
              AppMoneyText(
                money: position.adjustment,
                currency: data.currencies[position.adjustment.currencyId]!,
              ),
            ],
          ),
      ],
    ),
  );
}
