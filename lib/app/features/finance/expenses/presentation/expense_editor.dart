import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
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

Future<bool> showExpenseEditor(
  BuildContext context, {
  required AccessCubit access,
  required int branch,
  required ExpenseLookups lookups,
  required ExpensesRepository repository,
  Expense? original,
}) async {
  if (!ExpenseAccess.canWrite(access, branch)) return false;
  final submission = ExpenseSubmission(
    repository,
    access,
    branch,
    originalId: original?.id,
  );
  try {
    final result = await showAppFormDialog<bool>(
      context,
      (_) => ExpenseEditor(
        submission: submission,
        lookups: lookups,
        receipts: sl<ExpenseReceipts>(),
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
  });
  final ExpenseSubmission submission;
  final ExpenseLookups lookups;
  final ExpenseReceipts receipts;
  final Expense? original;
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
  late int? _category = widget.original?.categoryId;
  late int? _account = widget.original?.accountId;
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
    return success
        ? const EntityEditorSuccess(true)
        : EntityEditorFailure(submission.state.failure ?? ExpenseKeys.readOnly);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ExpenseSubmission, ExpenseSubmissionState>(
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
      return EntityEditor(
        config: EntityEditorConfig(
          titleKey: widget.original == null
              ? ExpenseKeys.add
              : ExpenseKeys.detail,
          saveLabelKey: state.posted ? ExpenseKeys.attach : ExpenseKeys.post,
          isDirty: () => _dirty && !state.completed,
          requireDirtyToSave: false,
          saving: state.busy || _imageBusy,
          canSave: authorized && valid && !_loading,
          isEditing: widget.original != null,
          onSave: () => _save(post: true),
          builder: (context, scope) => FormSection(
            children: [
              if (reason != null) AppText(reason),
              FormFieldRow(
                children: [
                  AppTextField(
                    controller: _amount,
                    labelKey: ExpenseKeys.amount,
                    fieldWidth: AppFieldWidth.medium,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    enabled: !locking && !state.posted,
                    textDirection: TextDirection.ltr,
                    onChanged: (_) => _changed(),
                    validator: (_) => _money == null
                        ? ExpenseKeys.invalidAmount.tr(context: context)
                        : null,
                  ),
                  _picker(
                    ExpenseKeys.account,
                    lookups.accounts.where((a) => a.active),
                    _account,
                    !locking && !state.posted,
                    (id) {
                      setState(() {
                        _account = id;
                        _dirty = true;
                      });
                      _loadQuote();
                    },
                    subtitle: (a) => lookups.currency(a.currencyId)?.code,
                  ),
                ],
              ),
              AppText.raw(
                '${ExpenseKeys.branch.tr(context: context)}: ${submission.access.state.snapshot?.viewableBranches.where((b) => b.id == submission.branch).firstOrNull?.name ?? CommonKeys.noValue.tr(context: context)}',
              ),
              if (currency != null)
                AppText.raw(lookups.currency(currency)?.code ?? ''),
              if (_quote != null && currency != _quote!.baseCurrencyId)
                AppFxRateField(
                  baseLabel:
                      lookups.currency(_quote!.baseCurrencyId)?.code ?? '',
                  options: null,
                  selection: null,
                  reason: '',
                  onChanged: (_) {},
                  onReasonChanged: (_) {},
                  canManual: false,
                  enabled: false,
                  legacyRate: FxRateSelection(FxRateSide.book, _quote!.quote),
                ),
              if (_loading) const AppText(ExpenseKeys.rate),
              if (_rateError)
                AppButton(
                  CommonKeys.retry,
                  variant: AppButtonVariant.outlined,
                  onPressed: locking ? null : _loadQuote,
                ),
              if (_rateError) const AppText(ExpenseKeys.rateUnavailable),
              FormFieldRow(
                children: [
                  _picker(
                    ExpenseKeys.category,
                    lookups.categories.where((a) => a.active),
                    _category,
                    !locking && !state.posted,
                    (id) => setState(() {
                      _category = id;
                      _dirty = true;
                    }),
                  ),
                  AppDatePickerField(
                    label: ExpenseKeys.date,
                    value: _date,
                    fieldWidth: AppFieldWidth.medium,
                    enabled: !locking && !state.posted,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _date = value;
                        _dirty = true;
                      });
                      _loadQuote();
                    },
                  ),
                ],
              ),
              FormFieldRow(
                children: [
                  _picker(
                    ExpenseKeys.payee,
                    lookups.parties,
                    _payee,
                    !locking && !state.posted,
                    (id) => setState(() {
                      _payee = id;
                      _dirty = true;
                    }),
                  ),
                  AppTextField(
                    controller: _reference,
                    labelKey: ExpenseKeys.reference,
                    fieldWidth: AppFieldWidth.medium,
                    enabled: !locking && !state.posted,
                    onChanged: (_) => _changed(),
                    validator: (value) => (value?.length ?? 0) > 100
                        ? ExpenseKeys.tooLong.tr(context: context)
                        : null,
                  ),
                ],
              ),
              FormFieldRow(
                children: [
                  AppTextField(
                    controller: _notes,
                    labelKey: ExpenseKeys.notes,
                    maxLines: 3,
                    fieldWidth: AppFieldWidth.full,
                    enabled: !locking && !state.posted,
                    onChanged: (_) => _changed(),
                  ),
                ],
              ),
              if (!state.busy && authorized)
                ExpenseReceiptField(
                  receipts: widget.receipts,
                  branch: submission.branch,
                  value: _receiptUrl,
                  onChanged: (path, url) {
                    setState(() {
                      _receiptPath = path;
                      _receiptUrl = url;
                      _dirty = true;
                    });
                  },
                  onBusy: (busy) {
                    if (mounted) setState(() => _imageBusy = busy);
                  },
                ),
              if (state.failure != null) AppText(state.failure!),
              if (_receiptPath != null && !state.posted)
                const AppText(ExpenseKeys.attachAfterPost),
              if (!state.posted)
                AppButtonGroup(
                  buttons: [
                    AppButton(
                      ExpenseKeys.saveDraft,
                      variant: AppButtonVariant.outlined,
                      onPressed: locking || !valid || _receiptPath != null
                          ? null
                          : () async {
                              if (scope.formKey.currentState?.validate() !=
                                  true)
                                return;
                              final outcome = await _save(post: false);
                              if (context.mounted &&
                                  outcome is EntityEditorSuccess)
                                Navigator.of(context).pop(true);
                            },
                    ),
                  ],
                ),
            ],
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
  }) => CoreEntityPickerField<int>(
    label: label.tr(context: context),
    selected: selected == null ? const [] : [selected],
    enabled: enabled,
    fieldWidth: AppFieldWidth.medium,
    options: [
      for (final item in options)
        AppEntityOption(
          value: item.id,
          label: item.name,
          subtitle: subtitle?.call(item),
        ),
    ],
    onChanged: (values) => onChanged(values.firstOrNull),
  );
}
