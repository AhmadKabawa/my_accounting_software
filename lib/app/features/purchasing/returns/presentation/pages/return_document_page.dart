import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../data/return_repository.dart';
import '../../domain/purchase_return.dart';
import '../../domain/return_access.dart';
import '../return_editor_cubit.dart';
import '../routing/returns_routes.dart';
import '../widgets/return_editor_fields.dart';
import '../widgets/return_values.dart';
import 'return_detail_page.dart';

class ReturnDocumentPage extends StatelessWidget {
  const ReturnDocumentPage({
    super.key,
    required this.repository,
    required this.access,
    this.id,
    this.invoice,
    this.warehouse,
    this.variant,
  });
  final ReturnRepository repository;
  final AccessCubit access;
  final int? id, invoice, warehouse, variant;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      final scope = ReturnAccess(state.snapshot);
      if (!state.isReady ||
          !scope.can(ReturnAccess.read) ||
          (id == null && !scope.canWrite)) {
        return DetailPageTemplate(
          titleKey: ReturnKeys.details,
          breadcrumb: ReturnsRoutes.breadcrumb(context, document: true),
          sections: const [],
          state: state.isReady || state.status == AccessStatus.failure
              ? AppPageState.error
              : AppPageState.loading,
          errorKey: state.isReady ? ErrorKeys.permission : null,
          onRetry: state.status == AccessStatus.failure ? access.retry : null,
        );
      }
      return BlocProvider(
        key: ValueKey((id, invoice, warehouse, variant, state.snapshot)),
        create: (_) => ReturnEditorCubit(
          repository,
          () =>
              ReturnAccess(access.state.isReady ? access.state.snapshot : null),
          id: id,
          invoiceId: invoice,
          warehouse: warehouse,
          variant: variant,
        )..load(),
        child: ReturnDocumentView(routeId: id),
      );
    },
  );
}

class ReturnDocumentView extends StatefulWidget {
  const ReturnDocumentView({super.key, this.routeId});
  final int? routeId;

  @override
  State<ReturnDocumentView> createState() => _ReturnDocumentViewState();
}

class _ReturnDocumentViewState extends State<ReturnDocumentView> {
  bool _confirming = false;

  Future<void> _advance(ReturnEditorCubit editor) async {
    if (editor.busy || _confirming) return;
    final action = editor.action;
    final preview = editor.preview;
    if (action != ReturnAction.save &&
        action != ReturnAction.checkRefund &&
        preview != null) {
      _confirming = true;
      final total = AmountFormatter.format(
        preview.total,
        currency: returnCurrency(
          preview.total.currencyId,
          editor.invoice?.currencyCode,
        ),
      );
      final confirmed = await showConfirmDialog(
        context,
        titleKey: _actionLabel(editor),
        messageKey: editor.draft.settlement == ReturnSettlement.cashRefund
            ? ReturnKeys.cashConfirmation
            : ReturnKeys.confirmation,
        messageArgs: {'pieces': preview.pieces.toString(), 'total': total},
        severity: ConfirmDialogSeverity.warning,
      );
      _confirming = false;
      if (!mounted || !confirmed || editor.action != action) return;
    }
    await editor.advance((returnId, amount, branch, supplier, draftId) async {
      if (!mounted) return;
      await FinanceRoutes.launchSupplierRefund(
        context,
        returnId: returnId,
        amount: amount,
        branch: branch,
        supplierRoleId: supplier,
        draftId: draftId,
      );
    });
    final saved = editor.record;
    if (!mounted || saved == null || widget.routeId != null || editor.dirty)
      return;
    context.replace(ReturnsRoutes.detailPath(saved.id));
  }

  Future<void> _leave(ReturnEditorCubit editor) async {
    if (editor.busy || _confirming) return;
    if (editor.dirty) {
      _confirming = true;
      final leave = await showConfirmDialog(
        context,
        titleKey: ReturnKeys.details,
        messageKey: TemplateKeys.unsavedChanges,
        severity: ConfirmDialogSeverity.warning,
      );
      _confirming = false;
      if (!mounted || !leave) return;
      editor.discard();
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(ReturnsRoutes.list.path);
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ReturnEditorCubit, ReturnEditorState>(
    builder: (context, state) {
      final editor = context.read<ReturnEditorCubit>();
      if (state is! ReturnEditorReady) {
        final error = state is ReturnEditorUnavailable ? state.reason : null;
        return DetailPageTemplate(
          titleKey: ReturnKeys.details,
          breadcrumb: ReturnsRoutes.breadcrumb(context, document: true),
          sections: const [],
          state: error == null ? AppPageState.loading : AppPageState.error,
          errorKey: error,
          onRetry:
              error == null ||
                  error == ErrorKeys.permission ||
                  error == ErrorKeys.notFound
              ? null
              : editor.load,
        );
      }
      if (editor.record case final row?) {
        if (!editor.canEdit || !editor.canWrite || editor.invoice == null) {
          return ReturnDetail(
            record: row,
            lines: editor.lines,
            access: editor.access(),
          );
        }
      }
      final blocker = editor.disabledReason;
      final preview = editor.preview;
      return LayoutBuilder(
        builder: (context, constraints) => FormPageTemplate(
          titleKey: editor.record == null ? ReturnKeys.add : ReturnKeys.details,
          contentWidth: AppComponentSize.detailContentWidth,
          dirty: editor.dirty,
          saving: editor.busy,
          onDiscard: editor.discard,
          onCancel: () => _leave(editor),
          onSave: editor.canWrite ? () => _advance(editor) : null,
          saveEnabled: blocker == null && !editor.busy,
          saveLabelKey: _actionLabel(editor),
          footerSummary: preview == null
              ? null
              : _Preview(preview, editor.invoice!.currencyCode),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: context.ui.spacing.md,
            children: [
              ReturnsRoutes.breadcrumb(
                context,
                document: true,
                onList: () => _leave(editor),
              ),
              if (editor.record case final row?) ...[
                AppText.raw(row.number),
                returnStatus(row.status),
              ],
              if (editor.error case final error?)
                InlineBanner(
                  messageKey: error,
                  variant: InlineBannerVariant.error,
                ),
              if (blocker != null && editor.error != blocker)
                InlineBanner(messageKey: blocker),
              if (editor.invoice?.hasDiscount == true &&
                  blocker != ReturnKeys.discountBlocked)
                const InlineBanner(messageKey: ReturnKeys.discountBlocked),
              if (editor.refund case final refund?) ...[
                AppText(
                  refund.posted ? ReturnKeys.refunded : ReturnKeys.refundDraft,
                ),
                if (refund.posted)
                  AppButton(
                    ReturnKeys.voucher,
                    variant: AppButtonVariant.outlined,
                    onPressed: editor.busy
                        ? null
                        : () => context.push(
                            FinanceRoutes.paymentPath(refund.id),
                          ),
                  ),
              ],
              ReturnEditorFields(
                editor,
                split:
                    constraints.maxWidth >=
                    ScreenEngine.documentSplitBreakpoint,
              ),
            ],
          ),
        ),
      );
    },
  );

  ReturnKeys _actionLabel(ReturnEditorCubit editor) => switch (editor.action) {
    ReturnAction.save => ReturnKeys.save,
    ReturnAction.refund =>
      editor.refund == null ? ReturnKeys.openRefund : ReturnKeys.resumeRefund,
    ReturnAction.checkRefund => ReturnKeys.checkRefund,
    ReturnAction.post => ReturnKeys.post,
    ReturnAction.retryPost => ReturnKeys.retryPost,
  };
}

class _Preview extends StatelessWidget {
  const _Preview(this.preview, this.currency);
  final ReturnPreview preview;
  final String currency;

  @override
  Widget build(BuildContext context) => AppMoneyDisplayBatch(
    kind: AppMoneyBatchKind.book,
    amounts: [preview.value, preview.tax, preview.total],
    child: StickySummaryBar(
      items: [
        StickySummaryItem(
          label: ReturnKeys.pieces,
          value: AppText.raw(preview.pieces.toString()),
        ),
        StickySummaryItem(
          label: ReturnKeys.value,
          value: returnAmount(preview.value, currency),
        ),
        StickySummaryItem(
          label: ReturnKeys.tax,
          value: returnAmount(preview.tax, currency),
        ),
        StickySummaryItem(
          label: ReturnKeys.preview,
          value: returnAmount(preview.total, currency),
        ),
      ],
    ),
  );
}
