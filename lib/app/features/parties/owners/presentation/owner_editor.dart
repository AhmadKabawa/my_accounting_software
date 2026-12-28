import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_lookup_field.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_failure.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_access.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_editor_cubit.dart';

Future<Owner?> showOwnerEditor(BuildContext context, OwnerRepository repository,
    AccessCubit access, {Owner? original}) {
  if (!OwnerAccess.canWrite(access) ||
      original == null && !access.can(Permissions.parties.view)) {
    return Future.value();
  }
  return showAppFormDialog<Owner>(context, (_) => OwnerEditor(
    repository: repository, access: access, original: original,
  ));
}

class OwnerEditor extends StatefulWidget {
  const OwnerEditor({super.key, required this.repository, required this.access, this.original});
  final OwnerRepository repository;
  final AccessCubit access;
  final Owner? original;
  @override
  State<OwnerEditor> createState() => _OwnerEditorState();
}

class _OwnerEditorState extends State<OwnerEditor> {
  late final _percentage = TextEditingController(text: widget.original?.draft.percentage?.toString());
  late bool _active = widget.original?.draft.active ?? true;
  PartyReference? _party;
  late final OwnerEditorCubit _cubit;
  late final Object _initial;
  Object get _snapshot => (_percentage.text.trim(), _active, _party?.id);

  @override
  void initState() {
    super.initState();
    _initial = _snapshot;
    _cubit = OwnerEditorCubit(widget.repository, widget.access, widget.original);
  }

  @override
  void dispose() {
    _percentage.dispose();
    _cubit.close();
    super.dispose();
  }

  bool get _allowed => _cubit.allowed;

  Future<EntityEditorOutcome> _save() async {
    if (!_allowed) return const EntityEditorFailure(ErrorKeys.permission);
    final raw = _percentage.text.trim();
    final percent = Decimal.tryParse(raw);
    final draft = OwnerDraft(partyId: widget.original?.draft.partyId ?? _party?.id ?? -1,
        percentage: percent, active: _active);
    if (raw.isNotEmpty && percent == null || !draft.isValid) {
      return const EntityEditorFailure(PartyKeys.invalid);
    }
    final response = await _cubit.save(draft);
    if (!mounted) return const EntityEditorFailure(ErrorKeys.permission);
    return response.fold((failure) {
      return EntityEditorFailure(switch (failure) {
        OwnerAlreadyExists() => OwnerKeys.duplicate,
        OwnerWritePending() => OwnerKeys.pending,
        _ => failure.messageKey,
      });
    }, EntityEditorSuccess.new);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: widget.access,
    builder: (context, state) => BlocBuilder<OwnerEditorCubit, OwnerEditorState>(
      bloc: _cubit,
      builder: (context, editorState) => EntityEditor(config: EntityEditorConfig(
      titleKey: widget.original == null ? OwnerKeys.create : PartyKeys.edit,
      isEditing: widget.original != null,
      requireDirtyToSave: widget.original != null,
      isDirty: () => _snapshot != _initial,
      canSave: _allowed,
      saving: editorState.busy,
      changes: _percentage,
      onSave: _save,
      builder: (context, scope) => FormSection(children: [
        if (editorState.blocked) const AppText(OwnerKeys.pending),
        if (widget.original == null)
          PartyLookupField(label: PartyKeys.chooseParty, selected: _party,
            enabled: _allowed && !scope.busy, onChanged: (value) {
              setState(() => _party = value);
              scope.changed();
              scope.clearFailure();
            })
        else if (widget.original!.party case final party?)
          AppText.raw(party.draft.name)
        else
          const AppText(PartyKeys.unavailableParty),
        AppTextField(controller: _percentage, labelKey: OwnerKeys.percentage,
          helperKey: OwnerKeys.percentageHelp,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          enabled: !scope.busy, onChanged: (_) => scope.clearFailure()),
        AppSwitch(value: _active, labelKey: PartyKeys.active,
          onChanged: !_allowed || scope.busy ? null : (value) {
            setState(() => _active = value);
            scope.changed();
          }),
      ]),
    )),
    ),
  );
}
