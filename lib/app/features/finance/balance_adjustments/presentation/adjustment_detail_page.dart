import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import '../data/adjustment_repository.dart';
import '../data/adjustment_lookups.dart';
import '../domain/adjustment_access.dart';
import '../domain/balance_adjustment.dart';
import 'adjustment_keys.dart';
import 'adjustment_money.dart';
import 'adjustment_editor.dart';
import 'adjustment_reverse_dialog.dart';

class AdjustmentDetailPage extends StatelessWidget {
  const AdjustmentDetailPage({
    super.key,
    required this.id,
    required this.access,
    required this.repository,
    required this.lookups,
  });
  final int id;
  final AccessCubit access;
  final AdjustmentRepository repository;
  final AdjustmentLookups lookups;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (_, state) {
      if (!access.can(AdjustmentAccess.read))
        return FinanceAccessPage(
          titleKey: AdjustmentKeys.detail,
          access: access,
        );
      return _Detail(
        key: ValueKey((id, state.snapshot)),
        id: id,
        access: access,
        repository: repository,
        lookups: lookups,
      );
    },
  );
}

class _Detail extends StatefulWidget {
  const _Detail({
    super.key,
    required this.id,
    required this.access,
    required this.repository,
    required this.lookups,
  });
  final int id;
  final AccessCubit access;
  final AdjustmentRepository repository;
  final AdjustmentLookups lookups;
  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  late Future<Either<Failure, BalanceAdjustment>> _data = widget.repository
      .detail(widget.id);
  bool _busy = false;
  bool get _canWrite => widget.access.can(AdjustmentAccess.manage);
  void _reload() => setState(() => _data = widget.repository.detail(widget.id));

  Future<void> _edit(BalanceAdjustment row) async {
    if (_busy || !_canWrite) return;
    setState(() => _busy = true);
    await showAdjustmentEditor(
      context,
      access: widget.access,
      repository: widget.repository,
      lookups: widget.lookups,
      original: row,
    );
    if (mounted) {
      setState(() => _busy = false);
      _reload();
    }
  }

  Future<void> _reverse(BalanceAdjustment row) async {
    if (_busy || !_canWrite) return;
    setState(() => _busy = true);
    await reverseAdjustmentDialog(
      context,
      widget.access,
      widget.repository,
      row.id,
    );
    if (mounted) {
      setState(() => _busy = false);
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final breadcrumb = FinanceBreadcrumb(
      section: AdjustmentKeys.title,
      onSectionTap: () => context.go(FinanceRoutes.balanceAdjustments.path),
    );
    return FutureBuilder<Either<Failure, BalanceAdjustment>>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null)
          return DetailPageTemplate(
            titleKey: AdjustmentKeys.detail,
            sections: const [],
            breadcrumb: breadcrumb,
            onRetry: _reload,
            state: snapshot.hasError
                ? AppPageState.error
                : AppPageState.loading,
          );
        return data.fold(
          (f) => DetailPageTemplate(
            titleKey: AdjustmentKeys.detail,
            sections: const [],
            breadcrumb: breadcrumb,
            onRetry: _reload,
            state: f is NotFoundFailure
                ? AppPageState.empty
                : AppPageState.error,
            errorKey: f.messageKey,
          ),
          (row) => DetailPageTemplate(
            titleKey: AdjustmentKeys.detail,
            breadcrumb: breadcrumb,
            detailHeader: AppDetailHeader(
              titleKey: AdjustmentKeys.detail,
              identity: adjustmentText(row.number),
              status: adjustmentStatus(row),
              amount: AppMoneyDisplayBatch(
                kind: AppMoneyBatchKind.book,
                amounts: row.draft ? [row.amount] : const [],
                child: adjustmentAmount(row),
              ),
              actions: [
                if (_canWrite && row.draft)
                  AppButton(
                    AdjustmentKeys.edit,
                    onPressed: _busy ? null : () => _edit(row),
                  ),
                if (_canWrite && row.canReverse)
                  AppButton(
                    AdjustmentKeys.reverse,
                    variant: AppButtonVariant.danger,
                    onPressed: _busy ? null : () => _reverse(row),
                  ),
              ],
            ),
            sections: [
              AppPageSection(
                children: [
                  AppDetailFields(
                    fields: [
                      AppDetailField(
                        AdjustmentKeys.party,
                        adjustmentText(row.partyName),
                      ),
                      AppDetailField(
                        AdjustmentKeys.currency,
                        AppText.raw(row.currency.code),
                      ),
                      AppDetailField(
                        AdjustmentKeys.side,
                        AppText(AdjustmentKeys.sideKey(row.side)),
                      ),
                      AppDetailField(
                        AdjustmentKeys.date,
                        AppDateText(value: row.date, dateOnly: true),
                      ),
                      AppDetailField(
                        AdjustmentKeys.reason,
                        adjustmentText(row.reason),
                      ),
                      AppDetailField(
                        AdjustmentKeys.notes,
                        adjustmentText(row.notes),
                      ),
                    ],
                  ),
                  if (!row.draft) const AppText(AdjustmentKeys.nativeOnly),
                  if (row.reversalOfId != null)
                    AppButton(
                      AdjustmentKeys.original,
                      onPressed: () => context.push(
                        FinanceRoutes.adjustmentPath(row.reversalOfId!),
                      ),
                    ),
                  if (row.status == 'REVERSED')
                    _ReversalLink(
                      repository: widget.repository,
                      originalId: row.id,
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReversalLink extends StatefulWidget {
  const _ReversalLink({required this.repository, required this.originalId});
  final AdjustmentRepository repository;
  final int originalId;
  @override
  State<_ReversalLink> createState() => _ReversalLinkState();
}

class _ReversalLinkState extends State<_ReversalLink> {
  late final _reversal = widget.repository.reversalFor(widget.originalId);
  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Either<Failure, BalanceAdjustment?>>(
        future: _reversal,
        builder: (context, snapshot) {
          final row = snapshot.data?.fold((_) => null, (r) => r);
          return row == null
              ? const AppText(AdjustmentKeys.unavailable)
              : AppButton(
                  AdjustmentKeys.reversal,
                  onPressed: () =>
                      context.push(FinanceRoutes.adjustmentPath(row.id)),
                );
        },
      );
}
