import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';
import 'package:accounting_software/app/features/sales/presentation/cubit/sales_return_cubit.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_return_line_card.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_return_summary.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_return_success.dart';
import 'package:accounting_software/app/features/sales/presentation/widgets/sales_values.dart';

class SalesReturnPage extends StatefulWidget {
  const SalesReturnPage({super.key, required this.id});
  final int id;

  @override
  State<SalesReturnPage> createState() => _SalesReturnPageState();
}

class _SalesReturnPageState extends State<SalesReturnPage> {
  late Future<Either<Failure, SalesReturnContext>> _context = _load();

  Future<Either<Failure, SalesReturnContext>> _load() =>
      sl<SalesRepository>().returnContext(widget.id);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _context,
    builder: (context, snapshot) {
      final result = snapshot.data;
      if (snapshot.connectionState == ConnectionState.waiting ||
          result == null) {
        return const DetailPageTemplate(
          titleKey: SalesKeys.returnDocument,
          sections: [],
          state: AppPageState.loading,
        );
      }
      return result.fold(
        (failure) => DetailPageTemplate(
          titleKey: SalesKeys.returnDocument,
          sections: const [],
          state: AppPageState.error,
          errorKey: failure.messageKey,
          onRetry: failure is PermissionFailure || failure is NotFoundFailure
              ? null
              : () => setState(() => _context = _load()),
        ),
        (data) => BlocProvider(
          create: (_) => SalesReturnCubit(sl<SalesRepository>(), data),
          child: const _ReturnEditor(),
        ),
      );
    },
  );
}

class _ReturnEditor extends StatefulWidget {
  const _ReturnEditor();

  @override
  State<_ReturnEditor> createState() => _ReturnEditorState();
}

class _ReturnEditorState extends State<_ReturnEditor> {
  UnsavedChangesGuard? _guard;
  int? _branch;
  bool _confirming = false;
  final _scanFocus = FocusNode();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = UnsavedChangesGuardScope.maybeOf(context);
    _guard = scope?.guard;
    _branch = scope?.activeBranchIndex;
  }

  @override
  void dispose() {
    _guard?.unregister(this);
    _scanFocus.dispose();
    super.dispose();
  }

  void _syncGuard(SalesReturnCubit cubit, SalesReturnState state) {
    final branch = _branch;
    if (branch == null) return;
    _guard?.updateForm(
      key: this,
      branchIndex: branch,
      dirty: state.dirty,
      confirm: () => _confirmExit(cubit),
      discard: cubit.discard,
    );
  }

  Future<bool> _confirmExit(SalesReturnCubit cubit) async {
    if (cubit.state.submitting || _confirming) return false;
    return !cubit.state.dirty ||
        await showConfirmDialog(
          context,
          titleKey: TemplateKeys.discardChanges,
          messageKey: TemplateKeys.unsavedChanges,
        );
  }

  Future<void> _submit(SalesReturnCubit cubit) async {
    if (_confirming || !cubit.canSubmit) return;
    if (cubit.state.retryRequired) {
      await cubit.post();
      return;
    }
    _confirming = true;
    try {
      final confirmed = await showConfirmDialog(
        context,
        titleKey: SalesKeys.postReturn,
        messageKey: SalesKeys.confirmReturn,
        messageArgs: {
          'amount': AmountFormatter.format(
            cubit.estimate,
            currency: cubit.context.invoice.currency,
          ),
          'method': refundLabel(cubit.state.method!).tr(context: context),
        },
        severity: ConfirmDialogSeverity.warning,
        confirmLabelKey: SalesKeys.postReturn,
      );
      if (confirmed && mounted) await cubit.post();
    } finally {
      _confirming = false;
    }
  }

  void _back(int id) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(SalesRoutes.invoice(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SalesReturnCubit>();
    final invoice = cubit.context.invoice;
    return BlocConsumer<SalesReturnCubit, SalesReturnState>(
      listener: (_, state) => _syncGuard(cubit, state),
      builder: (context, state) {
        if (state.posted case final posted?) {
          return SalesReturnSuccess(
            invoice: invoice,
            posted: posted,
            onBack: () => _back(invoice.id),
          );
        }
        final body = AppPageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: context.ui.spacing.md,
            children: [
              AppBreadcrumb(
                items: [
                  AppBreadcrumbItem(
                    label: SalesKeys.sales,
                    onTap: () => SalesRoutes.backToHistory(context),
                  ),
                  AppBreadcrumbItem.text(
                    label: invoice.number,
                    onTap: () => _back(invoice.id),
                  ),
                  const AppBreadcrumbItem(label: SalesKeys.returnDocument),
                ],
              ),
              const AppPageHeader(titleKey: SalesKeys.returnDocument),
              AppText.raw(invoice.number, type: AppTextType.docCode),
              saleAmount(invoice, prominent: true),
              if (state.error case final error?)
                InlineBanner(
                  messageKey: error,
                  variant: InlineBannerVariant.error,
                ),
              if (!cubit.hasRemaining)
                const InlineBanner(messageKey: SalesKeys.noRemaining)
              else ...[
                AppScanInput(
                  scanService: sl<ScanService>(),
                  labelKey: SalesKeys.barcode,
                  enabled: !state.locked,
                  focusNode: _scanFocus,
                  onScan: (event) => cubit.scan(event.value),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    SalesKeys.returnAll,
                    onPressed: state.locked ? null : cubit.all,
                  ),
                ),
                for (final line in cubit.context.lines)
                  SalesReturnLineCard(
                    key: ValueKey(line.id),
                    line: line,
                    cubit: cubit,
                    state: state,
                  ),
              ],
            ],
          ),
        );
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                _back(invoice.id),
          },
          child: Focus(
            autofocus: true,
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (!cubit.hasRemaining) return body;
                final summary = SalesReturnSummary(
                  cubit: cubit,
                  state: state,
                  onSubmit: () => _submit(cubit),
                );
                final padding = context.ui.padding.all(AppSpacing.md);
                if (constraints.maxWidth >=
                    ScreenEngine.compactContentBreakpoint) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: body),
                      SizedBox(
                        width: AppComponentSize.detailsPanelWidth.of(context),
                        child: SingleChildScrollView(
                          padding: padding,
                          child: summary,
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    Expanded(child: body),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: padding,
                        child: summary,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
