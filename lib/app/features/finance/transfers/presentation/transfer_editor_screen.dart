import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_access.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_draft.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_failure.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_repository.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_account_picker.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_rows.dart';

Future<void> showTransferEditor(BuildContext context, TransferRepository repository,
    AccessCubit access, {MoneyTransfer? original}) async {
  if (!access.can(TransferAccess.write) ||
      original != null && (original.status != TransferStatus.draft ||
        !TransferAccess.canAccount(access.state.snapshot, original.from.account) ||
        !TransferAccess.canAccount(access.state.snapshot, original.to.account))) return;
  final cubit = TransferEditorCubit(repository, access, original);
  try {
    TransferDraft? pending;
    if (original == null && repository is TransferRecovery) {
      final result = await (repository as TransferRecovery).pendingTransfer();
      if (!context.mounted || !cubit.allowed) return;
      final failure = result.fold((e) => e, (_) => null);
      if (failure != null) {
        MessageViewWidgets.showMessage(context, type: MessageType.error, messageKey: failure.messageKey);
        return;
      }
      pending = result.getOrElse(() => null);
      if (pending != null && !cubit.canAccounts(pending.fromAccount, pending.toAccount)) return;
    }
    final result = await showTransactionDialog<Object>(context,
      (_) => TransferEditor(cubit: cubit, original: original, pending: pending));
    if (result is TransferPostReceipt && context.mounted) {
      MessageViewWidgets.showMessage(context, type: MessageType.success,
        messageKey: result.fxDifferenceBase == null ? MoneyTransferKeys.fxUnavailable : MoneyTransferKeys.fxResult,
        messageArgs: {'amount': result.fxDifferenceBase?.toString() ?? ''});
    }
  } finally {
    await cubit.close();
  }
}

class TransferEditor extends StatefulWidget {
  const TransferEditor({super.key, required this.cubit, this.original, this.pending});
  final TransferDraft? pending;
  final TransferEditorCubit cubit;
  final MoneyTransfer? original;
  @override
  State<TransferEditor> createState() => _TransferEditorState();
}

class _TransferEditorState extends State<TransferEditor> {
  late TransferAccount? _from = widget.original?.from.account;
  late TransferAccount? _to = widget.original?.to.account;
  late DateTime _date = widget.original?.date.toLocal() ?? DateTime.now();
  late int? _partyId = widget.original?.partyId;
  late ({int id, String label})? _party = widget.original?.partyId == null || widget.original?.partyName == null
    ? null : (id: widget.original!.partyId!, label: widget.original!.partyName!);
  late final _sent = TextEditingController(text: widget.original?.from.amount.toString());
  late final _received = TextEditingController(text: widget.original?.to.amount.toString());
  late final _notes = TextEditingController(text: widget.original?.notes);
  late final _changes = Listenable.merge([_sent, _received, _notes]);
  late final Object _initial;
  Object get _snapshot => (_from?.id, _to?.id, _date, _partyId, _sent.text, _received.text, _notes.text);
  bool get _sameCurrency => _from != null && _to != null && _from!.currencyId == _to!.currencyId;

  @override
  void initState() {
    super.initState();
    if (widget.pending case final pending?) {
      _date = pending.date;
      _from = pending.fromAccount;
      _to = pending.toAccount;
      _sent.text = pending.sent.toPlainString();
      _received.text = pending.received.toPlainString();
      _notes.text = pending.notes ?? '';
      _partyId = pending.partyId;
    }
    _initial = _snapshot;
  }
  @override
  void dispose() {
    for (final controller in [_sent, _received, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  TransferDraft? get _draft {
    final from = _from, to = _to;
    final sent = Decimal.tryParse(_sent.text.trim());
    final received = _sameCurrency ? sent : Decimal.tryParse(_received.text.trim());
    if (from == null || to == null || sent == null || received == null) return null;
    return TransferDraft(fromAccount: from, toAccount: to, sent: Money(sent, from.currencyId),
      received: Money(received, to.currencyId), date: _date, partyId: _partyId, notes: _notes.text);
  }

  EntityEditorFailure _failure(Failure failure) => EntityEditorFailure(
    failure is TransferWritePending ? MoneyTransferKeys.pending : failure.messageKey,
  );

  Future<EntityEditorOutcome?> _save({required bool post}) async {
    final draft = _draft;
    if (draft == null || !draft.isValid) return const EntityEditorFailure(MoneyTransferKeys.invalid);
    if (!widget.cubit.canAccounts(draft.fromAccount, draft.toAccount)) {
      return const EntityEditorFailure(ErrorKeys.permission);
    }
    if (!post) {
      return (await widget.cubit.save(draft)).fold(_failure, EntityEditorSuccess.new);
    }
    final confirmed = await showConfirmDialog(context, titleKey: MoneyTransferKeys.post,
      messageKey: MoneyTransferKeys.confirmPost, severity: ConfirmDialogSeverity.warning,
      messageArgs: {
        'sent': AmountFormatter.format(draft.sent, currency: transferCurrency(draft.fromAccount)),
        'received': AmountFormatter.format(draft.received, currency: transferCurrency(draft.toAccount)),
        'from': draft.fromAccount.name, 'to': draft.toAccount.name,
      });
    if (!mounted || !confirmed) return null;
    return (await widget.cubit.post(draft)).fold(_failure, EntityEditorSuccess.new);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.cubit.access,
    builder: (_, _) => BlocBuilder<TransferEditorCubit, TransferEditorState>(
      bloc: widget.cubit,
      builder: (context, state) => EntityEditor(config: EntityEditorConfig(
        titleKey: widget.original == null ? MoneyTransferKeys.create : MoneyTransferKeys.detail,
        isEditing: widget.original != null,
        isDirty: () => _snapshot != _initial,
        changes: _changes, saving: state.busy, canSave: widget.cubit.allowed,
        saveLabelKey: widget.pending == null ? MoneyTransferKeys.post : MoneyTransferKeys.saveDraft,
        onSave: () => _save(post: widget.pending == null),
        secondaryAction: widget.pending != null ? null : EntityEditorSecondaryAction(labelKey: MoneyTransferKeys.saveDraft,
          enabled: widget.cubit.allowed, submit: () => _save(post: false)),
        builder: (_, scope) => _body(scope, state),
      )),
    ),
  );

  Widget _body(EntityEditorScope scope, TransferEditorState state) {
    final enabled = widget.pending == null && widget.cubit.allowed && !scope.busy;
    void change() {
      setState(() {});
      scope.changed();
      scope.clearFailure();
    }
    return FormSection(children: [
      if (widget.pending != null) const AppText(MoneyTransferKeys.recover),
      if (state.blocked) ...[
        const AppText(MoneyTransferKeys.pending),
        if ((state.pendingId ?? state.saved?.id) case final id?) AppText.raw(id.toString()),
      ],
      TransferAccountPicker(key: const ValueKey('source'), repository: widget.cubit.repository,
        access: widget.cubit.access, label: MoneyTransferKeys.from, selectedId: _from?.id, selected: _from,
        edit: true, excludeId: _to?.id, enabled: enabled, onChanged: (value) {
          _from = value;
          change();
        }),
      _balance(_from),
      TransferAccountPicker(key: const ValueKey('destination'), repository: widget.cubit.repository,
        access: widget.cubit.access, label: MoneyTransferKeys.to, selectedId: _to?.id, selected: _to,
        edit: true, excludeId: _from?.id, enabled: enabled, onChanged: (value) {
          _to = value;
          change();
        }),
      _balance(_to),
      AppDatePickerField(label: MoneyTransferKeys.date, value: _date, enabled: enabled, isRequired: true,
        onChanged: (value) { if (value != null) { _date = value; change(); } }),
      const AppText(MoneyTransferKeys.sourceHelp),
      if (_from case final account?) AppText.raw(account.currencyCode),
      AppMoneyInput.amount(controller: _sent, amountLabel: MoneyTransferKeys.sent,
        enabled: enabled, onAmountChanged: (_) => change()),
      if (!_sameCurrency) ...[
        const AppText(MoneyTransferKeys.destinationHelp),
        if (_to case final account?) AppText.raw(account.currencyCode),
        AppMoneyInput.amount(controller: _received, amountLabel: MoneyTransferKeys.received,
          enabled: enabled, onAmountChanged: (_) => change()),
        const AppText(MoneyTransferKeys.ratePreview),
        transferText(_draft?.ratePreview?.toString()),
      ],
      if (widget.cubit.access.can(Permissions.parties.view))
        PartiesRoutes.relatedPartyPicker(selected: _party, enabled: enabled,
          onChanged: (value) { _party = value; _partyId = value?.id; change(); })
      else if (_partyId != null) const AppText(MoneyTransferKeys.unavailable),
      AppTextField(controller: _notes, labelKey: MoneyTransferKeys.notes,
        enabled: enabled, maxLines: 3, onChanged: (_) => scope.clearFailure()),
    ]);
  }

  Widget _balance(TransferAccount? account) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const AppText(MoneyTransferKeys.balance),
    if (account?.balance case final balance?)
      transferAmount(TransferLeg(account!.id, balance.amount, account))
    else const AppText(MoneyTransferKeys.unavailable),
  ]);
}
