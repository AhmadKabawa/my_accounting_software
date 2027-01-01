import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment_repository.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_payment_cubit.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_payment_lookup.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';

Future<int?> showOwnerPayment(BuildContext context, AccessCubit access, Owner owner, OwnerMovementKind kind) async {
  if (!OwnerPaymentCubit.canStart(access, owner)) return null;
  final cubit = OwnerPaymentCubit(sl<OwnerPaymentRepository>(), access, owner);
  try {
    return await showTransactionDialog<int>(context, (_) => OwnerPaymentEditor(cubit: cubit, kind: kind));
  } finally {
    await cubit.close();
  }
}

AppKey ownerPaymentKind(OwnerMovementKind kind) => kind == OwnerMovementKind.withdrawal
    ? OwnerKeys.withdrawal : OwnerKeys.contribution;

class OwnerPaymentEditor extends StatefulWidget {
  const OwnerPaymentEditor({super.key, required this.cubit, required this.kind});
  final OwnerPaymentCubit cubit;
  final OwnerMovementKind kind;
  @override
  State<OwnerPaymentEditor> createState() => _OwnerPaymentEditorState();
}

class _OwnerPaymentEditorState extends State<OwnerPaymentEditor> {
  late OwnerMovementKind _kind = widget.kind;
  late int? _branch;
  OwnerPaymentReason? _reason;
  OwnerBankAccount? _account;
  OwnerPaymentMethod _method = OwnerPaymentMethod.bankTransfer;
  DateTime _date = DateTime.now();
  final _amount = TextEditingController(), _reference = TextEditingController(), _notes = TextEditingController();
  late final _changes = Listenable.merge([_amount, _reference, _notes]);
  late final Object _initial;
  bool _resuming = false, _checking = false;
  AppKey? _restoreFailure;

  Future<void> _restore() async {
    final branch = _branch;
    final repo = widget.cubit.repository;
    if (branch == null || repo is! OwnerPaymentRecovery || !widget.cubit.canSubmit(branch)) return;
    _checking = true;
    final result = await (repo as OwnerPaymentRecovery).pendingPayment(widget.cubit.owner.id, branch, _kind);
    if (!mounted || !widget.cubit.canSubmit(branch)) return;
    setState(() {
      _checking = false;
      result.fold((error) => _restoreFailure = error.messageKey, (draft) {
        if (draft == null) return;
        _resuming = true;
        _account = draft.account;
        _reason = draft.reason;
        _date = draft.date;
        _amount.text = draft.amount.toPlainString();
        _method = draft.method;
        _notes.text = draft.notes ?? '';
        _reference.text = draft.reference ?? '';
      });
    });
  }
  Object get _snapshot => (_kind, _branch, _date, _reason, _account, _method, _amount.text, _reference.text, _notes.text);

  @override
  void initState() {
    super.initState();
    final selected = widget.cubit.access.state.selectedBranchId;
    final branches = widget.cubit.access.state.snapshot?.viewableBranches.where((b) => b.canOperate).toList() ?? [];
    _branch = branches.any((b) => b.id == selected) ? selected : branches.firstOrNull?.id;
    _initial = _snapshot;
    _restore();
  }
  @override
  void dispose() {
    for (final controller in [_amount, _reference, _notes]) { controller.dispose(); }
    super.dispose();
  }

  Future<EntityEditorOutcome?> _post() async {
    final account = _account, reason = _reason, branch = _branch;
    final amount = Decimal.tryParse(_amount.text.trim());
    if (account == null || reason == null || branch == null || amount == null) {
      return const EntityEditorFailure(PartyKeys.invalid);
    }
    final draft = OwnerPaymentDraft(ownerId: widget.cubit.owner.id, partyId: widget.cubit.owner.draft.partyId,
      branchId: branch, kind: _kind, date: _date, reason: reason, account: account,
      amount: Money(amount, account.currencyId), method: _method,
      reference: _reference.text, notes: _notes.text);
    if (!draft.isValid) return const EntityEditorFailure(PartyKeys.invalid);
    if (!widget.cubit.canSubmit(branch)) return const EntityEditorFailure(ErrorKeys.permission);
    final confirmed = await showConfirmDialog(context, titleKey: ownerPaymentKind(_kind),
      messageKey: OwnerKeys.confirmPost, severity: ConfirmDialogSeverity.warning,
      messageArgs: {
        'owner': widget.cubit.owner.party!.draft.name,
        'amount': AmountFormatter.format(draft.amount, currency: CurrencyDisplay(currencyId: account.currencyId,
          decimalPlaces: account.places, label: account.currency)),
        'account': account.name,
      });
    if (!mounted || !confirmed) return null;
    final result = await widget.cubit.submit(draft);
    return result.fold((failure) => EntityEditorFailure(failure.messageKey), EntityEditorSuccess.new);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.cubit.access,
    builder: (_, _) => BlocBuilder<OwnerPaymentCubit, OwnerPaymentState>(
      bloc: widget.cubit,
      builder: (context, state) => EntityEditor(config: EntityEditorConfig(
        titleKey: ownerPaymentKind(_kind), changes: _changes, saving: state.busy,
        canSave: !_checking && _restoreFailure == null && widget.cubit.canSubmit(_branch), isDirty: () => _snapshot != _initial,
        saveLabelKey: OwnerKeys.post, onSave: _post,
        builder: (_, scope) => _body(scope, state),
      )),
    ),
  );

  Widget _body(EntityEditorScope scope, OwnerPaymentState state) {
    final enabled = !_checking && !_resuming && widget.cubit.canSubmit(_branch) && !scope.busy;
    final branches = widget.cubit.access.state.snapshot?.viewableBranches.where((branch) => branch.canOperate) ?? [];
    final repository = widget.cubit.repository;
    void change() {
      setState(() {});
      scope.changed();
      scope.clearFailure();
    }
    return FormSection(children: [
      if (_resuming) const AppText(PartyKeys.resumePayment),
      if (_restoreFailure case final failure?) AppText(failure),
      const AppText(PartyKeys.partyName),
      AppText.raw(widget.cubit.owner.party!.draft.name),
      if (state.blocked) ...[
        const AppText(OwnerKeys.pending),
        if (state.pendingId case final id?) AppText.raw(id.toString()),
      ],
      const AppText(OwnerKeys.bankOnly),
      CoreEntityPickerField<int>(
        label: OwnerKeys.branch.tr(context: context), isRequired: true, clearable: false, enabled: enabled,
        options: [for (final branch in branches) AppEntityOption(value: branch.id, label: branch.name)],
        selected: [if (_branch case final branch?) branch],
        onChanged: (values) {
          if (values.isNotEmpty) { _branch = values.first; _account = null; _restoreFailure = null; _restore(); change(); }
        }),
      CoreEntityPickerField<OwnerMovementKind>(
        label: PartyKeys.type.tr(context: context), clearable: false, enabled: enabled,
        options: [for (final kind in OwnerMovementKind.values)
          AppEntityOption(value: kind, label: ownerPaymentKind(kind).tr(context: context))],
        selected: [_kind], onChanged: (values) {
          if (values.isNotEmpty) { _kind = values.first; _reason = null; _restoreFailure = null; _restore(); change(); }
        }),
      AppDatePickerField(label: OwnerKeys.date, value: _date, enabled: enabled,
        onChanged: (value) { if (value != null) { _date = value; change(); } }),
      OwnerPaymentLookup<OwnerPaymentReason>(key: ValueKey(_kind), label: OwnerKeys.reason,
        load: (search, page) => repository.reasons(_kind, search, page),
        id: (reason) => reason.id, name: (reason) => reason.name, selected: _reason,
        allowed: () => widget.cubit.canSubmit(_branch), enabled: enabled, emptyKey: OwnerKeys.noReason,
        onEmpty: widget.cubit.access.canAny([Permissions.finance.manage, Permissions.accounting.manage])
          ? () => context.push(FinanceRoutes.paymentReasonsPath) : null,
        onChanged: (value) { _reason = value; change(); }),
      if (_branch case final branch?)
        OwnerPaymentLookup<OwnerBankAccount>(key: ValueKey(branch), label: OwnerKeys.account,
          load: (search, page) => repository.accounts(branch, search, page),
          id: (account) => account.id, name: (account) => account.name, selected: _account,
          allowed: () => widget.cubit.canSubmit(branch), enabled: enabled, emptyKey: OwnerKeys.noBank,
          onChanged: (value) { _account = value; change(); }),
      if (_account case final account?) ...[
        const AppText(PartyKeys.currency), AppText.raw(account.currency),
      ],
      const AppText(OwnerKeys.amountHelp),
      AppMoneyInput.amount(controller: _amount, amountLabel: OwnerKeys.amount,
        enabled: enabled, onAmountChanged: (_) => scope.clearFailure()),
      CoreEntityPickerField<OwnerPaymentMethod>(label: OwnerKeys.method.tr(context: context),
        enabled: enabled, clearable: false,
        options: [
          AppEntityOption(value: OwnerPaymentMethod.bankTransfer, label: OwnerKeys.bankTransfer.tr(context: context)),
          AppEntityOption(value: OwnerPaymentMethod.cheque, label: OwnerKeys.cheque.tr(context: context)),
        ],
        selected: [_method], onChanged: (values) {
          if (values.isNotEmpty) { _method = values.first; change(); }
        }),
      AppTextField(controller: _reference, labelKey: OwnerKeys.reference, enabled: enabled),
      AppTextField(controller: _notes, labelKey: OwnerKeys.notes, enabled: enabled, maxLines: 3),
    ]);
  }
}
