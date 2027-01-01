import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_state.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_editor_fields.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_editor_sections.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_lookup_field.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/presentation/dialogs/address_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';

class PartyRoleEditor extends StatefulWidget {
  const PartyRoleEditor({
    super.key, required this.cubit, this.original,
  });
  final PartyDetailCubit cubit;
  final PartyRole? original;
  @override
  State<PartyRoleEditor> createState() => _PartyRoleEditorState();
}

class _PartyRoleEditorState extends State<PartyRoleEditor> {
  late final PartyEditorFields _fields;
  PartyReference? _selectedParty;
  bool _existing = false;
  late final Object _initial;
  late final Listenable _changes;
  Object get _snapshot => (_fields.snapshot, _existing, _selectedParty?.id);
  bool _blocked = false;
  bool _suggesting = false;
  bool _suggestFailed = false;
  int _codeRevision = 0;

  Future<void> _suggest(EntityEditorScope scope) async {
    final cubit = widget.cubit;
    final service = cubit.repository;
    if (service is! PartyCodeSuggestions || !cubit.access.manage || _suggesting) return;
    final before = cubit.access.scopeKey?.call();
    final revision = _codeRevision;
    setState(() { _suggesting = true; _suggestFailed = false; });
    final result = await (service as PartyCodeSuggestions).suggestCode(cubit.kind);
    if (!mounted) return;
    setState(() => _suggesting = false);
    if (cubit != widget.cubit || cubit.isClosed || !cubit.access.manage ||
        before != cubit.access.scopeKey?.call() || cubit.state.busy ||
        _blocked || revision != _codeRevision) return;
    result.fold((_) => setState(() => _suggestFailed = true), (code) {
      _fields.code.text = code;
      scope.changed();
      scope.clearFailure();
    });
  }
  final _addresses = <CustomerAddressDraft>[];

  @override
  void initState() {
    super.initState();
    _fields = PartyEditorFields(widget.cubit.kind, widget.original);
    _fields.code.addListener(() => _codeRevision++);
    _existing = widget.original == null && !widget.cubit.access.manage;
    _initial = _snapshot;
    _changes = Listenable.merge(_fields.controllers);
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  Future<EntityEditorOutcome> _save() async {
    if (widget.cubit.state.busy || _blocked) {
      return const EntityEditorFailure(PartyKeys.invalid);
    }
    final cubit = widget.cubit;
    final role = _fields.role(cubit.kind);
    final knownPartyId = widget.original?.partyId ??
        (_existing ? _selectedParty?.id : null);
    final party = _existing ||
        !cubit.access.manage || widget.original?.party == null &&
            widget.original != null ? null : _fields.identity;
    if (role == null || !role.isValid ||
        knownPartyId == null && party == null ||
        !(party?.isValid ?? true)) {
      return const EntityEditorFailure(PartyKeys.invalid);
    }
    final saved = await cubit.save(PartySaveRequest(
      role: role, party: party, partyId: knownPartyId,
      roleId: widget.original?.id,
      expectedPartyUpdatedAt: widget.original?.party?.updatedAt,
      expectedRoleUpdatedAt: widget.original?.updatedAt,
      addresses: List.unmodifiable(_addresses),
    ));
    if (saved != null) return EntityEditorSuccess(saved);
    final failure = cubit.state.writeFailure;
    if (mounted && failure is PartySaveVerificationFailure) {
      setState(() => _blocked = true);
    }
    return EntityEditorFailure(failure?.messageKey ?? CommonKeys.unknownError);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PartyDetailCubit, PartyDetailState>(
    bloc: widget.cubit,
    builder: (context, state) {
      final newRole = widget.original == null;
      final title = newRole
          ? widget.cubit.kind == PartyKind.supplier
              ? PartyKeys.newSupplier : PartyKeys.newCustomer
          : PartyKeys.edit;
      return EntityEditor(config: EntityEditorConfig(
        titleKey: title,
        isEditing: !newRole,
        isDirty: () => _snapshot != _initial || _addresses.isNotEmpty,
        changes: _changes,
        saving: state.busy,
        canSave: widget.cubit.access.write(widget.cubit.kind) &&
          !_blocked,
        onSave: _save,
        builder: (context, scope) => _body(state, scope),
      ));
    },
  );

  Future<void> _address(EntityEditorScope scope, [int? index]) async {
    final draft = await showAppFormDialog<CustomerAddressDraft>(
      context, (_) => AddressEditor(cubit: widget.cubit, draftOnly: true,
        initialDraft: index == null ? null : _addresses[index]),
    );
    if (!mounted || draft == null) return;
    setState(() {
      if (draft.isDefault) {
        for (var i = 0; i < _addresses.length; i++) {
          final old = _addresses[i];
          if (old.isDefault) {
            _addresses[i] = CustomerAddressDraft(address: old.address,
              label: old.label, city: old.city, phone: old.phone);
          }
        }
      }
      if (index == null) {
        _addresses.add(draft);
      } else {
        _addresses[index] = draft;
      }
    });
    scope.changed();
  }

  Widget _body(PartyDetailState state, EntityEditorScope scope) {
    final enabled = !scope.busy && !_blocked;
    void changed() {
      setState(() {});
      scope.changed();
      scope.clearFailure();
    }
    return FormSection(children: [
        if (_blocked && state.writeFailure != null)
          InlineBanner(messageKey: state.writeFailure!.messageKey,
              variant: InlineBannerVariant.warning),
        if (widget.original == null) ...[
          if (widget.cubit.access.manage)
            Wrap(
              spacing: context.ui.spacing.sm,
              children: [
                AppButton(PartyKeys.newParty,
                  variant: !_existing ? AppButtonVariant.primary :
                      AppButtonVariant.outlined,
                  onPressed: enabled ? () => setState(() {
                    _existing = false;
                    scope.changed();
                  }) : null),
                AppButton(PartyKeys.existingParty,
                  variant: _existing ? AppButtonVariant.primary :
                      AppButtonVariant.outlined,
                  onPressed: enabled ? () => setState(() {
                    _existing = true;
                    scope.changed();
                  }) : null),
              ],
            ),
          if (_existing)
            PartyLookupField(
              label: PartyKeys.chooseParty, selected: _selectedParty,
              enabled: enabled,
              onChanged: (value) {
                _selectedParty = value;
                changed();
              },
            ),
        ],
        if (!_existing)
          PartyIdentityFields(
            fields: _fields,
            enabled: enabled && widget.cubit.access.manage &&
                (widget.original == null || widget.original!.party != null),
            onChanged: changed,
          ),
        context.ui.spacing.gap(AppSpacing.sm),
        if (widget.original == null && widget.cubit.access.manage &&
            widget.cubit.repository is PartyCodeSuggestions)
          AppButton(PartyKeys.suggestCode, variant: AppButtonVariant.outlined,
            isLoading: _suggesting,
            onPressed: enabled && !_suggesting ? () => _suggest(scope) : null),
        if (_suggestFailed) const AppText(CommonKeys.unknownError),
        PartyRoleFields(
          fields: _fields, kind: widget.cubit.kind, enabled: enabled,
          onChanged: changed,
        ),
        if (widget.original == null && widget.cubit.kind == PartyKind.customer &&
            widget.cubit.access.manage)
          FormSection(title: PartyKeys.addresses, children: [
            for (var index = 0; index < _addresses.length; index++)
              Row(children: [
                Expanded(child: AppText.raw(_addresses[index].address)),
                AppIconButton(AppIcons.edit, tooltipKey: PartyKeys.edit,
                  onPressed: enabled ? () => _address(scope, index) : null),
                AppIconButton(AppIcons.delete, tooltipKey: PartyKeys.removeAddress,
                  onPressed: enabled ? () {
                    setState(() => _addresses.removeAt(index));
                    scope.changed();
                  } : null),
              ]),
            Align(alignment: AlignmentDirectional.centerStart,
              child: AppButton(PartyKeys.addAddress, icon: AppIcons.add,
                variant: AppButtonVariant.outlined,
                onPressed: enabled && _addresses.length < 50
                    ? () => _address(scope) : null)),
          ]),
      ],
    );
  }
}
