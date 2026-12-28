import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';

import '../domain/revaluation_repository.dart';
import '../domain/revaluation.dart';
import 'revaluation_cubit.dart';
import 'revaluation_keys.dart';
import 'revaluation_page.dart';
import 'revaluation_positions.dart';
import 'revaluation_status.dart';

typedef _K = RevaluationKeys;

class RevaluationPeriodDetail extends StatelessWidget {
  const RevaluationPeriodDetail({super.key, required this.access});
  final AccessCubit access;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<RevaluationEditorCubit, RevaluationState>(
    builder: (context, state) {
      final cubit = context.read<RevaluationEditorCubit>();
      final data = state.data;
      final period = data?.periods
          .where((item) => item.id == state.period)
          .firstOrNull;
      final breadcrumb = AppBreadcrumb(
        items: [
          AppBreadcrumbItem(
            label: _K.title,
            onTap: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(FinanceRoutes.revaluation.path);
              }
            },
          ),
          const AppBreadcrumbItem(label: _K.period),
        ],
      );
      if (period == null || data == null) {
        return DetailPageTemplate(
          titleKey: _K.period,
          breadcrumb: breadcrumb,
          sections: const [],
          state: state.error != null
              ? AppPageState.error
              : data == null
              ? AppPageState.loading
              : AppPageState.empty,
          errorKey: state.error,
          onRetry: () => cubit.read(state.period),
        );
      }
      final draft = data.draft;
      final status = draft == null
          ? RevaluationStatus.notStarted
          : draft.reversal != null
          ? RevaluationStatus.reversed
          : draft.journal != null
          ? RevaluationStatus.posted
          : RevaluationStatus.draft;
      final canManage = _canManage(cubit);
      return DetailPageTemplate(
        titleKey: _K.period,
        breadcrumb: breadcrumb,
        detailHeader: AppDetailHeader(
          titleKey: _K.period,
          identity: AppText.raw(period.label),
          status: revaluationStatus(status),
          actions: [
            if (canManage && period.canDraft && draft?.journal == null)
              AppButton(
                _K.draftAction,
                onPressed: () => _run(
                  context,
                  cubit,
                  RevaluationAction.draft,
                  period.id,
                  _K.draftAction,
                  _K.description,
                ),
              ),
            if (canManage &&
                period.canDraft &&
                draft != null &&
                draft.journal == null &&
                draft.positions.any((position) => !position.adjustment.isZero))
              AppButton(
                _K.postAction,
                onPressed: () => _run(
                  context,
                  cubit,
                  RevaluationAction.post,
                  period.id,
                  _K.postAction,
                  _K.confirmPost,
                ),
              ),
            if (canManage &&
                period.canReverse &&
                draft?.journal != null &&
                draft?.reversal == null)
              AppButton(
                _K.reverseAction,
                onPressed: () => _run(
                  context,
                  cubit,
                  RevaluationAction.reverse,
                  period.id,
                  _K.reverseAction,
                  _K.confirmReverse,
                ),
              ),
          ],
        ),
        sections: [
          AppPageSection(
            children: [
              AppDetailFields(
                fields: [
                  AppDetailField(
                    _K.endDate,
                    AppDateText(
                      value: draft?.date ?? period.end,
                      dateOnly: true,
                    ),
                  ),
                ],
              ),
              if (draft != null) RevaluationPositions(data: data, draft: draft),
            ],
          ),
        ],
      );
    },
  );

  bool _canManage(RevaluationEditorCubit cubit) =>
      access.state.selectedBranchId == cubit.branch &&
      access.canOperate(RevaluationPage.manage);

  Future<void> _run(
    BuildContext context,
    RevaluationEditorCubit cubit,
    RevaluationAction action,
    int period,
    _K title,
    _K message,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      titleKey: title,
      messageKey: message,
      severity: ConfirmDialogSeverity.warning,
      onConfirm: () async {
        if (!_canManage(cubit)) return ErrorKeys.permission;
        return cubit.run(action, period);
      },
    );
    if (confirmed && !cubit.isClosed) await cubit.read(period);
  }
}
