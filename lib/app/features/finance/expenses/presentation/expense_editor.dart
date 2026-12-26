import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_fx_rate/app_fx_rate_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_access.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_receipt_field.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_submission.dart';

part 'sections/expense_editor_fields.dart';

Future<bool> showExpenseEditor(
  BuildContext context, {
  required AccessCubit access,
  required int branch,
  required ExpenseLookups lookups,
  required ExpensesRepository repository,
  required ExpenseReceipts receipts,
  Expense? original,
  int? categoryId,
}) async {
  if (!ExpenseAccess.canWrite(access, branch)) return false;
  final user = access.state.snapshot?.userId;
  final lastAccount = user == null || original != null
      ? null
      : await repository.lastCashAccount(user, branch);
  if (!context.mounted ||
      access.state.snapshot?.userId != user ||
      !ExpenseAccess.canWrite(access, branch))
    return false;
  final submission = ExpenseSubmission(
    repository,
    access,
    branch,
    originalId: original?.id,
  );
  try {
    final result = await showTransactionDialog<bool>(
      context,
      (_) => ExpenseEditor(
        submission: submission,
        lookups: lookups,
        receipts: receipts,
        categoryId: categoryId,
        lastCashAccount: lastAccount,
        original: original,
      ),
    );
    // A confirmed draft can exist even if the user closed after failed posting.
    return result == true || submission.state.id != null;
  } finally {
    await submission.close();
  }
}

class ExpenseEditor extends StatefulWidget {
  const ExpenseEditor({
    super.key,
    required this.submission,
    required this.lookups,
    required this.receipts,
    this.original,
    this.categoryId,
    this.lastCashAccount,
  });
  final ExpenseSubmission submission;
  final ExpenseLookups lookups;
  final ExpenseReceipts receipts;
  final Expense? original;
  final int? categoryId, lastCashAccount;
  @override
  State<ExpenseEditor> createState() => _ExpenseEditorState();
}

class _ExpenseEditorState extends State<ExpenseEditor> {
  late final _amount = TextEditingController(
    text: widget.original?.money.toPlainString(),
  );
  late final _reference = TextEditingController(
    text: widget.original?.reference,
  );
  late final _notes = TextEditingController(text: widget.original?.notes);
  late int? _category =
      widget.original?.categoryId ??
      (lookups.category(widget.categoryId)?.active == true
          ? widget.categoryId
          : null);
  late int? _account =
      widget.original?.accountId ??
      lookups.accountDefault(_category, widget.lastCashAccount);
  bool _showLegacyPayee = false;
  late int? _payee = widget.original?.payeeId;
  late DateTime _date = widget.original?.date ?? DateTime.now();
  ExpenseQuote? _quote;
  bool _dirty = false, _loading = false, _rateError = false, _imageBusy = false;
  String? _receiptPath, _receiptUrl;
  int _request = 0;
  ExpenseLookups get lookups => widget.lookups;
  ExpenseSubmission get submission => widget.submission;
  ExpenseOption? get account =>
      lookups.accounts.where((a) => a.id == _account && a.active).firstOrNull;
  int? get currency => account?.currencyId;

  ExpensePayeeKind? get _payeeKind => lookups.category(_category)?.payeeKind;

  Iterable<ExpenseOption> get _eligiblePayees sync* {
    final eligible = lookups.eligiblePayees(_payeeKind);
    yield* eligible;
    final original = widget.original;
    final savedPayee = original?.payeeId;
    if (savedPayee != null &&
        _payee == savedPayee &&
        !eligible.any((option) => option.id == savedPayee)) {
      final label = original?.payee;
      if (label != null) yield ExpenseOption(savedPayee, label);
    }
  }

  void _selectCategory(int? category) {
    setState(() {
      _category = category;
      _dirty = true;
      if (_payee != widget.original?.payeeId &&
          !_eligiblePayees.any((option) => option.id == _payee))
        _payee = null;
    });
  }

  @override
  void initState() {
    super.initState();
    if (_account != null) _loadQuote();
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _updateFields(VoidCallback update) => setState(update);

  void _changed() => setState(() => _dirty = true);

  Future<void> _loadQuote() async {
    final version = ++_request;
    final id = currency;
    setState(() {
      _loading = id != null;
      _quote = null;
      _rateError = false;
    });
    if (id == null) return;
    final result = await submission.repository.quote(
      submission.branch,
      id,
      _date,
    );
    if (!mounted || version != _request) return;
    setState(() {
      _loading = false;
      result.fold((_) => _rateError = true, (quote) => _quote = quote);
    });
  }

  Money? get _money {
    if (currency == null) return null;
    try {
      final result = Money.parse(_amount.text, currency!);
      return result.isPositive && result.amount.scale <= 4 ? result : null;
    } on FormatException {
      return null;
    }
  }

  ExpenseDraft? get _draft {
    final amount = _money;
    final quote = _quote;
    final account = this.account;
    if (amount == null ||
        quote == null ||
        account == null ||
        _category == null ||
        !lookups.categories.any((c) => c.id == _category && c.active))
      return null;
    return ExpenseDraft(
      branchId: submission.branch,
      categoryId: _category!,
      accountId: account.id,
      amount: amount,
      date: _date,
      rate: quote,
      payeeId: _payee,
      reference: _reference.text.trim().isEmpty ? null : _reference.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );
  }

  Future<EntityEditorOutcome> _save({required bool post}) async {
    final draft = _draft;
    if (draft == null) return const EntityEditorFailure(ExpenseKeys.required);
    final success = await submission.submit(
      draft,
      post: post,
      receipt: _receiptPath,
    );
    final user = submission.access.state.snapshot?.userId;
    if (success && user != null && account?.cash == true) {
      await submission.repository.rememberCashAccount(
        user,
        submission.branch,
        draft.accountId,
      );
    }
    return success
        ? const EntityEditorSuccess(true)
        : EntityEditorFailure(submission.state.failure ?? ExpenseKeys.readOnly);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ExpenseSubmission, ExpenseSubmissionState>(
        bloc: submission,
        builder: (context, state) {
          final authorized = ExpenseAccess.canWrite(
            submission.access,
            submission.branch,
          );
          final locking = state.busy || _imageBusy || !authorized;
          final valid = _draft != null && _reference.text.trim().length <= 100;
          final reason = !authorized
              ? ExpenseKeys.readOnly
              : lookups.accounts.every((a) => !a.active)
              ? ExpenseKeys.noAccounts
              : lookups.categories.every((a) => !a.active)
              ? ExpenseKeys.noCategories
              : !valid
              ? ExpenseKeys.required
              : null;
          final money = _money;
          final currencyDisplay = lookups.currency(currency)?.display;
          return EntityEditor(
            config: EntityEditorConfig(
              titleKey: widget.original == null
                  ? ExpenseKeys.add
                  : ExpenseKeys.detail,
              saveLabelKey: state.posted
                  ? ExpenseKeys.attach
                  : ExpenseKeys.post,
              isDirty: () => _dirty && !state.completed,
              requireDirtyToSave: false,
              saving: state.busy || _imageBusy,
              canSave: authorized && valid && !_loading,
              isEditing: widget.original != null,
              onSave: () => _save(post: true),
              secondaryAction: state.posted
                  ? null
                  : EntityEditorSecondaryAction(
                      labelKey: ExpenseKeys.saveDraft,
                      enabled: !locking && valid && _receiptPath == null,
                      submit: () => _save(post: false),
                    ),
              footerSummary: money != null && currencyDisplay != null
                  ? AppMoneyDisplayBatch(
                      amounts: const [],
                      kind: AppMoneyBatchKind.book,
                      child: AppBatchedMoneyText.resolved(
                        money: money,
                        currency: currencyDisplay,
                      ),
                    )
                  : null,
              builder: (context, scope) => _buildFields(
                context,
                state,
                authorized: authorized,
                locking: locking,
                reason: reason,
              ),
            ),
          );
        },
      );

  Widget _picker(
    ExpenseKeys label,
    Iterable<ExpenseOption> options,
    int? selected,
    bool enabled,
    ValueChanged<int?> onChanged, {
    String? Function(ExpenseOption)? subtitle,
    List<AppEntityFilter<int>>? filters,
  }) => CoreEntityPickerField<int>(
    label: label.tr(context: context),
    selected: selected == null ? const [] : [selected],
    enabled: enabled,
    fieldWidth: AppFieldWidth.medium,
    filters: filters,
    sorts: [
      AppEntitySort(
        id: 'name',
        label: label.tr(context: context),
        compare: (a, b) {
          final name = a.label.toLowerCase().compareTo(b.label.toLowerCase());
          return name == 0 ? a.value.compareTo(b.value) : name;
        },
      ),
    ],
    initialLocalSortId: 'name',
    options: [
      for (final item in options)
        AppEntityOption(
          value: item.id,
          label: item.name,
          subtitle: subtitle?.call(item),
          data: item,
        ),
    ],
    onChanged: (values) => onChanged(values.firstOrNull),
  );
}
