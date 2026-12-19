import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_state.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';

class AddressEditor extends StatefulWidget {
  const AddressEditor({super.key, required this.cubit, this.row});
  final PartyDetailCubit cubit;
  final CustomerAddress? row;
  @override
  State<AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends State<AddressEditor> {
  late final TextEditingController _address, _label, _city, _phone;
  late bool _default;
  bool _dirty = false;
  bool _invalid = false;

  @override
  void initState() {
    super.initState();
    final draft = widget.row?.draft;
    _address = TextEditingController(text: draft?.address);
    _label = TextEditingController(text: draft?.label);
    _city = TextEditingController(text: draft?.city);
    _phone = TextEditingController(text: draft?.phone);
    _default = draft?.isDefault ?? false;
  }

  @override
  void dispose() {
    for (final field in [_address, _label, _city, _phone]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final draft = CustomerAddressDraft(
      address: _address.text, label: _label.text, city: _city.text,
      phone: _phone.text, isDefault: _default,
    );
    if (!draft.isValid) {
      setState(() => _invalid = true);
      return;
    }
    final saved = await widget.cubit.saveAddress(draft, id: widget.row?.id);
    if (saved != null && mounted) Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PartyDetailCubit, PartyDetailState>(
    bloc: widget.cubit,
    builder: (context, state) => AppFormDialog(
      titleKey: widget.row == null ? PartyKeys.addAddress : PartyKeys.edit,
      dirty: _dirty, busy: state.busy, isEditing: widget.row != null,
      errorKey: state.writeFailure?.messageKey,
      saveEnabled: widget.cubit.access.manage && !state.busy,
      onSave: _save,
      child: Form(
        onChanged: () => setState(() {
          _dirty = true;
          _invalid = false;
        }),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_invalid)
              const InlineBanner(messageKey: PartyKeys.invalid,
                  variant: InlineBannerVariant.error),
            AppTextField(controller: _label, labelKey: PartyKeys.addressLabel,
                enabled: !state.busy),
            AppTextField(controller: _city, labelKey: PartyKeys.city,
                enabled: !state.busy),
            AppTextField(controller: _address, labelKey: PartyKeys.address,
                enabled: !state.busy),
            AppTextField(controller: _phone, labelKey: PartyKeys.phone,
                enabled: !state.busy, keyboardType: TextInputType.phone),
            AppButton(
              PartyKeys.defaultAddress,
              icon: _default ? AppIcons.check : AppIcons.add,
              variant: _default ? AppButtonVariant.primary :
                  AppButtonVariant.outlined,
              onPressed: state.busy ? null : () => setState(() {
                _default = !_default;
                _dirty = true;
              }),
            ),
          ],
        ),
      ),
    ),
  );
}
