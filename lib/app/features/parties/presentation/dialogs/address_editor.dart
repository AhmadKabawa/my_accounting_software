import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_state.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';

class AddressEditor extends StatefulWidget {
  const AddressEditor({super.key, required this.cubit, this.row, this.draftOnly = false, this.initialDraft});
  final PartyDetailCubit cubit;
  final CustomerAddress? row;
  final bool draftOnly;
  final CustomerAddressDraft? initialDraft;
  @override
  State<AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends State<AddressEditor> {
  late final TextEditingController _address, _label, _city, _phone;
  late bool _default;
  bool _blocked = false;
  late final Object _initial;
  late final _changes = Listenable.merge([_address, _label, _city, _phone]);
  Object get _snapshot => (_address.text.trim(), _label.text.trim(),
    _city.text.trim(), _phone.text.trim(), _default);

  @override
  void initState() {
    super.initState();
    final draft = widget.initialDraft ?? widget.row?.draft;
    _address = TextEditingController(text: draft?.address);
    _label = TextEditingController(text: draft?.label);
    _city = TextEditingController(text: draft?.city);
    _phone = TextEditingController(text: draft?.phone);
    _default = draft?.isDefault ?? false;
    _initial = _snapshot;
  }

  @override
  void dispose() {
    for (final field in [_address, _label, _city, _phone]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<EntityEditorOutcome> _save() async {
    final draft = CustomerAddressDraft(
      address: _address.text, label: _label.text, city: _city.text,
      phone: _phone.text, isDefault: _default,
    );
    if (!draft.isValid) return const EntityEditorFailure(PartyKeys.invalid);
    if (widget.draftOnly) return EntityEditorSuccess(draft);
    if (_blocked) return const EntityEditorFailure(PartyKeys.invalid);
    final saved = await widget.cubit.saveAddress(draft, id: widget.row?.id);
    if (mounted && widget.cubit.state.writeFailure is PartySaveVerificationFailure) {
      setState(() => _blocked = true);
    }
    return saved != null ? EntityEditorSuccess(saved) : EntityEditorFailure(
      widget.cubit.state.writeFailure?.messageKey ?? CommonKeys.unknownError);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<PartyDetailCubit, PartyDetailState>(
    bloc: widget.cubit,
    builder: (context, state) => EntityEditor(config: EntityEditorConfig(
      titleKey: widget.row == null ? PartyKeys.addAddress : PartyKeys.edit,
      isEditing: widget.row != null || widget.initialDraft != null,
      isDirty: () => _snapshot != _initial,
      changes: _changes,
      saving: state.busy,
      canSave: widget.cubit.access.manage && !_blocked,
      onSave: _save,
      builder: (context, scope) => FormSection(children: [
        FormFieldRow(children: [
          AppTextField(controller: _label, labelKey: PartyKeys.addressLabel,
            fieldWidth: AppFieldWidth.medium, enabled: !scope.busy,
            onChanged: (_) => scope.clearFailure()),
          AppTextField(controller: _city, labelKey: PartyKeys.city,
            fieldWidth: AppFieldWidth.medium, enabled: !scope.busy,
            onChanged: (_) => scope.clearFailure()),
        ]),
        AppTextField(controller: _address, labelKey: PartyKeys.address,
          enabled: !scope.busy, onChanged: (_) => scope.clearFailure()),
        AppTextField(controller: _phone, labelKey: PartyKeys.phone,
          fieldWidth: AppFieldWidth.medium, enabled: !scope.busy,
          keyboardType: TextInputType.phone, onChanged: (_) => scope.clearFailure()),
        AppButton(PartyKeys.defaultAddress,
          icon: _default ? AppIcons.check : AppIcons.add,
          variant: _default ? AppButtonVariant.primary : AppButtonVariant.outlined,
          onPressed: scope.busy ? null : () {
            setState(() => _default = !_default);
            scope.changed();
          }),
      ]),
    )),
  );
}
