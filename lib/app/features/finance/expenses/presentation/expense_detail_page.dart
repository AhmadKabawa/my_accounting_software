import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_access.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_detail_actions.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_editor.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expenses_list_config.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

class ExpenseDetailPage extends StatelessWidget {
  const ExpenseDetailPage({
    super.key,
    required this.id,
    required this.access,
    required this.repository,
    required this.receipts,
    this.readBranch,
  });
  final int? id, readBranch;
  final AccessCubit access;
  final ExpensesRepository repository;
  final ExpenseReceipts receipts;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      final branch = readBranch ?? state.selectedBranchId;
      if (branch == null || !ExpenseAccess.canViewBranch(access, branch)) {
        return FinanceAccessPage(titleKey: ExpenseKeys.detail, access: access);
      }
      final id = this.id;
      if (id == null)
        return const FinanceStatusPage(titleKey: ExpenseKeys.detail);
      return _ExpenseDetail(
        key: ValueKey((state, id, branch)),
        id: id,
        branch: branch,
        access: access,
        repository: repository,
        receipts: receipts,
      );
    },
  );
}

class _ExpenseDetail extends StatefulWidget {
  const _ExpenseDetail({
    super.key,
    required this.id,
    required this.branch,
    required this.access,
    required this.repository,
    required this.receipts,
  });
  final int id, branch;
  final AccessCubit access;
  final ExpensesRepository repository;
  final ExpenseReceipts receipts;
  @override
  State<_ExpenseDetail> createState() => _ExpenseDetailState();
}

class _ExpenseDetailState extends State<_ExpenseDetail> {
  late Future<Either<Failure, Expense>> _row = _load();
  Future<Either<Failure, Expense>> _load() =>
      widget.repository.detail(widget.branch, widget.id);
  AppKey? _actionError;
  bool _busy = false;
  void _reload() => setState(() {
    _row = _load();
    _actionError = null;
  });
  bool get canWrite => ExpenseAccess.canWrite(widget.access, widget.branch);

  Future<void> _edit(Expense row) async {
    setState(() {
      _busy = true;
      _actionError = null;
    });
    final result = await widget.repository.lookups(
      widget.branch,
      readParties: widget.access.can(ExpenseAccess.parties),
    );
    if (!mounted) return;
    final lookups = result.fold((failure) {
      _actionError = failure.messageKey;
      return null;
    }, (lookups) => lookups);
    if (lookups != null) {
      await showExpenseEditor(
        context,
        access: widget.access,
        branch: widget.branch,
        lookups: lookups,
        receipts: widget.receipts,
        repository: widget.repository,
        original: row,
      );
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (lookups != null) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final breadcrumb = FinanceBreadcrumb(
      section: ExpenseKeys.title,
      onSectionTap: () => context.go('/finance/expenses'),
      parentName: ExpenseKeys.detail.tr(context: context),
    );
    return FutureBuilder<Either<Failure, Expense>>(
      future: _row,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null)
          return DetailPageTemplate(
            titleKey: ExpenseKeys.detail,
            sections: const [],
            breadcrumb: breadcrumb,
            state: snapshot.hasError
                ? AppPageState.error
                : AppPageState.loading,
            onRetry: _reload,
          );
        return data.fold(
          (failure) => DetailPageTemplate(
            titleKey: ExpenseKeys.detail,
            sections: const [],
            breadcrumb: breadcrumb,
            state: failure is NotFoundFailure
                ? AppPageState.empty
                : AppPageState.error,
            errorKey: failure.messageKey,
            onRetry: _reload,
          ),
          (row) => DetailPageTemplate(
            titleKey: ExpenseKeys.detail,
            breadcrumb: breadcrumb,
            detailHeader: AppDetailHeader(
              titleKey: ExpenseKeys.detail,
              identity: row.reference == null
                  ? null
                  : expenseText(row.reference),
              status: expenseStatus(row),
              amount: AppMoneyDisplayBatch(
                kind: AppMoneyBatchKind.book,
                amounts: row.draft ? [row.money] : const [],
                child: row.draft
                    ? AppBatchedMoneyText(
                        money: row.money,
                        currency: row.currency.display,
                        textType: AppTextType.amountKpi,
                      )
                    : AppBatchedMoneyText.resolved(
                        money: row.money,
                        currency: row.currency.display,
                        textType: AppTextType.amountKpi,
                      ),
              ),
              actions: [
                if (row.draft && canWrite)
                  AppButton(
                    ExpenseKeys.post,
                    onPressed: _busy ? null : () => _edit(row),
                  ),
                if (row.posted &&
                    !row.reversal &&
                    ExpenseAccess.canReverse(widget.access, widget.branch))
                  AppButton(
                    ExpenseKeys.reverse,
                    variant: AppButtonVariant.danger,
                    onPressed: () async {
                      final reversed = await showExpenseReverse(
                        context,
                        widget.repository,
                        widget.access,
                        row,
                      );
                      if (mounted && reversed) _reload();
                    },
                  ),
                if (row.canAttach && canWrite)
                  AppButton(
                    row.receipt == null
                        ? ExpenseKeys.attach
                        : ExpenseKeys.replace,
                    variant: AppButtonVariant.outlined,
                    onPressed: () async {
                      final changed = await showExpenseReceiptEditor(
                        context,
                        widget.repository,
                        widget.receipts,
                        widget.access,
                        row,
                      );
                      if (mounted && changed) _reload();
                    },
                  ),
              ],
            ),
            sections: [
              AppPageSection(
                children: [
                  if (_actionError != null) AppText(_actionError!),
                  if (!canWrite) const AppText(ExpenseKeys.readOnly),
                  AppDetailFields(
                    fields: [
                      AppDetailField(
                        ExpenseKeys.branch,
                        expenseText(
                          widget.access.state.snapshot?.viewableBranches
                              .where((b) => b.id == row.branchId)
                              .firstOrNull
                              ?.name,
                        ),
                      ),
                      AppDetailField(
                        ExpenseKeys.date,
                        AppDateText(value: row.date, dateOnly: true),
                      ),
                      AppDetailField(
                        ExpenseKeys.category,
                        expenseText(row.category),
                      ),
                      AppDetailField(
                        ExpenseKeys.account,
                        expenseText(row.account),
                      ),
                      AppDetailField(ExpenseKeys.payee, expenseText(row.payee)),
                      AppDetailField(
                        ExpenseKeys.reference,
                        expenseText(row.reference),
                      ),
                      if (row.quote != null)
                        AppDetailField(
                          ExpenseKeys.rate,
                          expenseText(row.quote),
                        ),
                      AppDetailField(ExpenseKeys.notes, expenseText(row.notes)),
                    ],
                  ),
                ],
              ),
            ],
            sideSections: [
              if (row.reviewed)
                AppPageSection(
                  titleKey: ExpenseReviewKeys.title,
                  children: [
                    AppDetailFields(
                      fields: [
                        AppDetailField(
                          ExpenseReviewKeys.reviewedAt,
                          AppDateText(value: row.reviewedAt),
                        ),
                        AppDetailField(
                          ExpenseReviewKeys.note,
                          expenseText(row.reviewNote),
                        ),
                      ],
                    ),
                  ],
                ),
              AppPageSection(
                titleKey: ExpenseKeys.receipt,
                children: [
                  if (row.receipt case final path?)
                    ExpenseReceiptPreview(
                      receipts: widget.receipts,
                      branch: row.branchId,
                      path: path,
                    )
                  else
                    const AppText(ExpenseKeys.receiptAbsent),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
