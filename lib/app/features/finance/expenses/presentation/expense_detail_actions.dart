import 'package:flutter/material.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_logo_thumb/app_logo_thumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_access.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_receipt_field.dart';

Future<bool> showExpenseReverse(
  BuildContext context,
  ExpensesRepository repository,
  AccessCubit access,
  Expense row,
) async {
  if (!row.posted ||
      row.reversal ||
      !ExpenseAccess.canReverse(access, row.branchId))
    return false;
  final reason = TextEditingController();
  try {
    return await showAppFormDialog<bool>(
          context,
          (dialogContext) => EntityEditor(
            config: EntityEditorConfig(
              titleKey: ExpenseKeys.reverse,
              subtitleKey: ExpenseKeys.confirmReverse,
              saveLabelKey: ExpenseKeys.reverse,
              isDirty: () => reason.text.isNotEmpty,
              changes: reason,
              builder: (_, scope) => AppTextField(
                controller: reason,
                labelKey: ExpenseKeys.reverseReason,
                enabled: !scope.busy,
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? ExpenseKeys.required.tr(context: dialogContext)
                    : null,
              ),
              onSave: () async {
                final confirmed = await showConfirmDialog(
                  dialogContext,
                  titleKey: ExpenseKeys.reverse,
                  messageKey: ExpenseKeys.confirmReverse,
                  severity: ConfirmDialogSeverity.critical,
                  confirmLabelKey: ExpenseKeys.reverse,
                  onConfirm: () async {
                    if (!ExpenseAccess.canReverse(access, row.branchId))
                      return ExpenseKeys.readOnly;
                    final result = await repository.reverse(
                      row.id,
                      reason.text.trim(),
                    );
                    return result.fold(
                      (failure) => failure.messageKey,
                      (_) => null,
                    );
                  },
                );
                return confirmed ? const EntityEditorSuccess(true) : null;
              },
            ),
          ),
        ) ??
        false;
  } finally {
    reason.dispose();
  }
}

Future<bool> showExpenseReceiptEditor(
  BuildContext context,
  ExpensesRepository repository,
  ExpenseReceipts receipts,
  AccessCubit access,
  Expense row,
) async {
  if (!row.canAttach || !ExpenseAccess.canWrite(access, row.branchId))
    return false;
  return await showAppFormDialog<bool>(
        context,
        (_) => _ReceiptEditor(
          repository: repository,
          receipts: receipts,
          access: access,
          row: row,
        ),
      ) ??
      false;
}

class _ReceiptEditor extends StatefulWidget {
  const _ReceiptEditor({
    required this.repository,
    required this.receipts,
    required this.access,
    required this.row,
  });
  final ExpensesRepository repository;
  final ExpenseReceipts receipts;
  final AccessCubit access;
  final Expense row;
  @override
  State<_ReceiptEditor> createState() => _ReceiptEditorState();
}

class _ReceiptEditorState extends State<_ReceiptEditor> {
  String? _path, _url;
  bool _busy = false;
  @override
  Widget build(BuildContext context) => EntityEditor(
    config: EntityEditorConfig(
      titleKey: ExpenseKeys.attach,
      saveLabelKey: ExpenseKeys.attach,
      isDirty: () => _path != null,
      saving: _busy,
      canSave: _path != null,
      builder: (_, scope) => ExpenseReceiptField(
        receipts: widget.receipts,
        branch: widget.row.branchId,
        value: _url,
        onChanged: (path, url) => setState(() {
          _path = path;
          _url = url;
        }),
        onBusy: (busy) {
          if (mounted) setState(() => _busy = busy);
        },
      ),
      onSave: () async {
        final path = _path;
        if (path == null ||
            !ExpenseAccess.canWrite(widget.access, widget.row.branchId)) {
          return const EntityEditorFailure(ExpenseKeys.readOnly);
        }
        final result = await widget.repository.attach(widget.row.id, path);
        return result.fold(
          (failure) => EntityEditorFailure(failure.messageKey),
          (_) => const EntityEditorSuccess(true),
        );
      },
    ),
  );
}

class ExpenseReceiptPreview extends StatefulWidget {
  const ExpenseReceiptPreview({
    super.key,
    required this.receipts,
    required this.branch,
    required this.path,
  });
  final ExpenseReceipts receipts;
  final int branch;
  final String path;
  @override
  State<ExpenseReceiptPreview> createState() => _ExpenseReceiptPreviewState();
}

class _ExpenseReceiptPreviewState extends State<ExpenseReceiptPreview> {
  late Future<Either<Failure, String>> _preview = _load();
  Future<Either<Failure, String>> _load() =>
      widget.receipts.preview(widget.branch, widget.path);
  @override
  void didUpdateWidget(covariant ExpenseReceiptPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path || oldWidget.branch != widget.branch)
      _preview = _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Either<Failure, String>>(
    future: _preview,
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (data == null && !snapshot.hasError)
        return const AppText(ExpenseKeys.receiptPresent);
      if (data != null && data.isRight()) {
        return AppLogoThumb(
          url: data.fold((_) => null, (url) => url),
          label: ExpenseKeys.receipt.tr(context: context),
          size: AppLogoSize.large,
          fallbackIcon: AppIcons.image,
        );
      }
      return AppButton(
        CommonKeys.retry,
        variant: AppButtonVariant.outlined,
        onPressed: () => setState(() => _preview = _load()),
      );
    },
  );
}
