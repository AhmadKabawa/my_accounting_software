import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import '../data/adjustment_repository.dart';
import '../data/adjustment_lookups.dart';
import '../domain/adjustment_access.dart';
import '../domain/balance_adjustment.dart';
import '../domain/adjustment_submission.dart';
import 'adjustment_keys.dart';
import 'adjustment_options_cubit.dart';
import 'adjustment_money.dart';

class AdjustmentEditorForm extends StatefulWidget {
  const AdjustmentEditorForm({
    super.key,
    required this.access,
    required this.repository,
    required this.lookups,
    required this.options,
    this.partyId,
    this.currencyId,
    this.original,
  });
  final AccessCubit access;
  final AdjustmentRepository repository;
  final AdjustmentLookups lookups;
  final AdjustmentOptionsReady options;
  final int? partyId, currencyId;
  final BalanceAdjustment? original;

  @override
  State<AdjustmentEditorForm> createState() => _AdjustmentEditorFormState();
}

class _AdjustmentEditorFormState extends State<AdjustmentEditorForm> {
  late final _submission = AdjustmentSubmission(
    read: widget.repository.detail,
    save: widget.repository.saveDraft,
    post: widget.repository.post,
    allowed: () => mounted && widget.access.can(AdjustmentAccess.manage),
    originalId: widget.original?.id,
  );
  late final _amount = TextEditingController(
    text: widget.original?.amount.toPlainString(),
  );
  late final _notes = TextEditingController(text: widget.original?.notes);
  late int? _party = widget.original?.partyId ?? _validParty(widget.partyId);
  late int? _currency =
      widget.original?.currency.id ?? _validCurrency(widget.currencyId);
  late int? _reason =
      widget.options.reasons.any((r) => r.id == widget.original?.reasonId)
      ? widget.original!.reasonId
      : AdjustmentLookups.defaultReason(widget.options.reasons, null);
  late AdjustmentSide? _side = widget.original?.side;
  late DateTime _date = widget.original?.date ?? DateTime.now();
  Money? _balance;
  int _balanceGeneration = 0;
  bool _dirty = false, _busy = false;

  int? _validParty(int? id) =>
      widget.options.parties.any((p) => p.id == id) ? id : null;
  int? _validCurrency(int? id) =>
      widget.options.currencies.any((c) => c.id == id) ? id : null;
  List<AdjustmentOption> get _parties => [
    ...widget.options.parties,
    if (widget.original case final original?)
      if (original.partyName != null &&
          !widget.options.parties.any((p) => p.id == original.partyId))
        AdjustmentOption(original.partyId, original.partyName!),
  ];
  List<AdjustmentCurrency> get _currencies => [
    ...widget.options.currencies,
    if (widget.original case final original?)
      if (!widget.options.currencies.any((c) => c.id == original.currency.id))
        original.currency,
  ];
  AdjustmentCurrency? get _unit =>
      _currencies.where((c) => c.id == _currency).firstOrNull;
  AdjustmentDraft? get _draft {
    final party = _party, currency = _currency, reason = _reason, side = _side;
    if (party == null || currency == null || reason == null || side == null)
      return null;
    try {
      final draft = AdjustmentDraft(
        partyId: party,
        amount: Money.parse(_amount.text, currency),
        side: side,
        reasonId: reason,
        date: _date,
        notes: _notes.text,
      );
      return draft.isValid ? draft : null;
    } on FormatException {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadBalance();
    _defaultReason();
  }

  Future<void> _defaultReason() async {
    final user = widget.access.state.snapshot?.userId;
    if (user == null || widget.original != null) return;
    final last = await widget.lookups.lastReason(user);
    if (mounted && !_dirty)
      setState(
        () => _reason = AdjustmentLookups.defaultReason(
          widget.options.reasons,
          last,
        ),
      );
  }

  Future<void> _loadBalance() async {
    final generation = ++_balanceGeneration;
    _balance = null;
    final party = _party, currency = _currency;
    if (party == null ||
        currency == null ||
        widget.access.state.snapshot?.isSuperAdmin != true)
      return;
    final result = await widget.lookups.balance(party, currency);
    if (mounted &&
        generation == _balanceGeneration &&
        widget.access.state.snapshot?.isSuperAdmin == true) {
      setState(() => _balance = result.fold((_) => null, (r) => r));
    }
  }

  void _change(VoidCallback update, {bool balance = false}) {
    setState(() {
      _dirty = true;
      update();
      if (balance) _balance = null;
    });
    if (balance) _loadBalance();
  }

  Future<EntityEditorOutcome?> _save(bool post) async {
    final draft = _draft;
    if (_busy || draft == null)
      return const EntityEditorFailure(ErrorKeys.validation);
    if (post &&
        !await showConfirmDialog(
          context,
          titleKey: AdjustmentKeys.post,
          messageKey: AdjustmentKeys.confirmPost,
          severity: ConfirmDialogSeverity.warning,
        ))
      return null;
    if (!mounted || !widget.access.can(AdjustmentAccess.manage)) {
      return const EntityEditorFailure(ErrorKeys.permission);
    }
    setState(() => _busy = true);
    final result = await _submission.submit(draft, shouldPost: post);
    if (mounted) setState(() => _busy = false);
    final user = widget.access.state.snapshot?.userId;
    if (result.isRight() && user != null)
      await widget.lookups.rememberReason(user, draft.reasonId);
    return result.fold(
      (f) => EntityEditorFailure(f.messageKey),
      (_) => const EntityEditorSuccess(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final canSave =
        !_busy && draft != null && widget.access.can(AdjustmentAccess.manage);
    return EntityEditor(
      config: EntityEditorConfig(
        titleKey: widget.original == null
            ? AdjustmentKeys.add
            : AdjustmentKeys.edit,
        saveLabelKey: AdjustmentKeys.post,
        isDirty: () => _dirty,
        isEditing: widget.original != null,
        saving: _busy,
        canSave: canSave,
        onSave: () => _save(true),
        secondaryAction: EntityEditorSecondaryAction(
          labelKey: AdjustmentKeys.saveDraft,
          enabled: canSave,
          submit: () => _save(false),
        ),
        footerSummary: adjustmentSummary(_unit, _balance, draft),
        builder: (_, scope) => FormSection(
          children: [
            FormFieldRow(
              children: [
                _picker(
                  AdjustmentKeys.party,
                  _party,
                  _parties,
                  (id) => _change(() => _party = id, balance: true),
                ),
                _picker(
                  AdjustmentKeys.currency,
                  _currency,
                  _currencies
                      .map((c) => AdjustmentOption(c.id, c.code))
                      .toList(),
                  (id) => _change(() => _currency = id, balance: true),
                ),
              ],
            ),
            const AppText(AdjustmentKeys.side),
            AppButtonGroup(
              buttons: [
                for (final side in AdjustmentSide.values)
                  AppButton(
                    AdjustmentKeys.sideKey(side),
                    variant: _side == side
                        ? AppButtonVariant.primary
                        : AppButtonVariant.outlined,
                    onPressed: _busy ? null : () => _change(() => _side = side),
                  ),
              ],
            ),
            FormFieldRow(
              children: [
                AppTextField(
                  controller: _amount,
                  labelKey: AdjustmentKeys.amount,
                  enabled: !_busy,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => _change(() {}),
                  isRequired: true,
                ),
                _picker(
                  AdjustmentKeys.reason,
                  _reason,
                  widget.options.reasons,
                  (id) => _change(() => _reason = id),
                ),
                AppDatePickerField(
                  label: AdjustmentKeys.date,
                  value: _date,
                  enabled: !_busy,
                  onChanged: (date) {
                    if (date != null) _change(() => _date = date);
                  },
                ),
              ],
            ),
            AppTextField(
              controller: _notes,
              labelKey: AdjustmentKeys.notes,
              maxLines: 3,
              enabled: !_busy,
              onChanged: (_) => _change(() {}),
            ),
          ],
        ),
      ),
    );
  }

  Widget _picker(
    AppKey label,
    int? id,
    List<AdjustmentOption> options,
    ValueChanged<int?> onChanged,
  ) => CoreEntityPickerField<int>.fromSource(
    label: label.tr(context: context),
    enabled: !_busy,
    selected: id == null ? const [] : [id],
    source: EntityPickerSource<int>(
      canRead:
          label != AdjustmentKeys.party ||
          widget.access.can(AdjustmentAccess.readParties),
      unknownItemLabel: AdjustmentKeys.unavailable.tr(context: context),
      options: [
        for (final o in options) AppEntityOption(value: o.id, label: o.label),
      ],
    ),
    onChanged: (values) {
      if (!_busy) onChanged(values.firstOrNull);
    },
  );

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }
}
