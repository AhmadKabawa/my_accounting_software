import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_review.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_detail_actions.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_cubit.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_keys.dart';

Future<void> showExpenseReviewDialog(
  BuildContext context,
  ExpenseReviewCubit cubit,
  ExpenseReview row,
) async {
  if (!cubit.canMark(row)) return;
  final note = TextEditingController();
  try {
    final changed = await showAppFormDialog<bool>(
      context,
      (_) => _ReviewDialog(cubit: cubit, row: row, note: note),
    );
    if (changed == true && !cubit.isClosed) await cubit.refresh();
  } finally {
    note.dispose();
  }
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog({
    required this.cubit,
    required this.row,
    required this.note,
  });
  final ExpenseReviewCubit cubit;
  final ExpenseReview row;
  final TextEditingController note;
  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  @override
  Widget build(BuildContext context) => EntityEditor(
    config: EntityEditorConfig(
      titleKey: ExpenseReviewKeys.mark,
      saveLabelKey: ExpenseReviewKeys.mark,
      isDirty: () => widget.note.text.isNotEmpty,
      requireDirtyToSave: false,
      changes: widget.note,
      canSave: widget.cubit.canMark(widget.row),
      builder: (context, scope) => FormSection(
        children: [
          AppMoneyText(
            money: widget.row.money,
            currency: widget.row.currency.display,
          ),
          _ReviewReceipt(cubit: widget.cubit, row: widget.row),
          AppTextField(
            controller: widget.note,
            labelKey: ExpenseReviewKeys.note,
            maxLines: 3,
            enabled: !scope.busy,
          ),
        ],
      ),
      onSave: () async {
        final result = await widget.cubit.mark(
          widget.row,
          widget.note.text.trim().isEmpty ? null : widget.note.text.trim(),
        );
        return result.fold(
          (failure) => EntityEditorFailure(failure.messageKey),
          (_) => const EntityEditorSuccess(true),
        );
      },
    ),
  );
}

class _ReviewReceipt extends StatefulWidget {
  const _ReviewReceipt({required this.cubit, required this.row});
  final ExpenseReviewCubit cubit;
  final ExpenseReview row;
  @override
  State<_ReviewReceipt> createState() => _ReviewReceiptState();
}

class _ReviewReceiptState extends State<_ReviewReceipt> {
  late final _detail = widget.cubit.expenses.detail(
    widget.row.branch,
    widget.row.id,
  );
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _detail,
    builder: (context, snapshot) {
      final result = snapshot.data;
      if (result == null) return const AppText(ExpenseKeys.receipt);
      return result.fold((failure) => AppText(failure.messageKey), (expense) {
        final path = expense.receipt;
        return path == null
            ? const AppText(ExpenseKeys.receiptAbsent)
            : ExpenseReceiptPreview(
                receipts: sl<ExpenseReceipts>(),
                branch: widget.row.branch,
                path: path,
              );
      });
    },
  );
}
