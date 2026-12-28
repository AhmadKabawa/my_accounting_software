import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:flutter/material.dart';

import '../../domain/org_pos_failure_keys.dart';
import '../../domain/org_pos_repository.dart';
import '../localization/org_pos_keys.dart';
import '../org_pos_form_cubit.dart';
import 'org_pos_picker.dart';

class OrgPosIdentityFields extends StatefulWidget {
  const OrgPosIdentityFields({
    super.key,
    required this.cubit,
    required this.enabled,
  });

  final OrgPosFormCubit cubit;
  final bool enabled;

  @override
  State<OrgPosIdentityFields> createState() => _OrgPosIdentityFieldsState();
}

class _OrgPosIdentityFieldsState extends State<OrgPosIdentityFields> {
  late final _name = TextEditingController(text: widget.cubit.state.draft.name);
  late final _code = TextEditingController(text: widget.cubit.state.draft.code);

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FormFieldRow(
    children: [
      AppTextField(
        controller: _name,
        labelKey: OrgPosKeys.nameLabel,
        fieldWidth: AppFieldWidth.medium,
        isRequired: true,
        enabled: widget.enabled,
        onChanged: (name) =>
            widget.cubit.change(widget.cubit.state.draft.copyWith(name: name)),
      ),
      AppTextField(
        controller: _code,
        labelKey: OrgPosKeys.code,
        fieldWidth: AppFieldWidth.medium,
        isRequired: true,
        enabled: widget.enabled,
        onChanged: (code) =>
            widget.cubit.change(widget.cubit.state.draft.copyWith(code: code)),
      ),
    ],
  );
}

class OrgPosCashboxField extends StatelessWidget {
  const OrgPosCashboxField({
    super.key,
    required this.cubit,
    required this.enabled,
  });

  final OrgPosFormCubit cubit;
  final bool enabled;

  @override
  Widget build(BuildContext context) => OrgPosPicker<int>(
    label: OrgPosKeys.cashbox,
    enabled: enabled,
    requiredField: true,
    selected: cubit.state.draft.cashbox,
    load: (search, page) => cubit.repository.options(
      cubit.branch,
      OrgPosReferenceKind.cashbox,
      search,
      page,
    ),
    onChanged: (value) =>
        cubit.change(cubit.state.draft.copyWith(cashbox: value)),
  );
}

class OrgPosConfigurationFields extends StatelessWidget {
  const OrgPosConfigurationFields({
    super.key,
    required this.cubit,
    required this.enabled,
  });

  final OrgPosFormCubit cubit;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final draft = cubit.state.draft;
    return FormFieldRow(
      children: [
        OrgPosPicker<int>(
          label: OrgPosKeys.warehouse,
          enabled: enabled,
          requiredField: true,
          selected: draft.warehouse,
          load: (search, page) => cubit.repository.options(
            cubit.branch,
            OrgPosReferenceKind.warehouse,
            search,
            page,
          ),
          onChanged: (value) =>
              cubit.change(cubit.state.draft.copyWith(warehouse: value)),
        ),
        OrgPosPicker<int>(
          label: OrgPosKeys.bank,
          enabled: enabled,
          selected: draft.bank,
          load: (search, page) => cubit.repository.options(
            cubit.branch,
            OrgPosReferenceKind.bank,
            search,
            page,
          ),
          onChanged: (value) => cubit.change(
            cubit.state.draft.copyWith(bank: value, clearBank: value == null),
          ),
        ),
      ],
    );
  }
}

class OrgPosTerminalFields extends StatelessWidget {
  const OrgPosTerminalFields({
    super.key,
    required this.cubit,
    required this.enabled,
    this.includeCashbox = false,
  });

  final OrgPosFormCubit cubit;
  final bool enabled;
  final bool includeCashbox;

  @override
  Widget build(BuildContext context) {
    final canConfigure = enabled && !cubit.configurationLocked;
    return Column(
      spacing: context.ui.spacing.md,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OrgPosIdentityFields(cubit: cubit, enabled: enabled),
        if (cubit.configurationLocked)
          const InlineBanner(
            messageKey: OrgPosFailureKey.openShift,
            variant: InlineBannerVariant.warning,
          ),
        if (includeCashbox)
          FormFieldRow(
            children: [OrgPosCashboxField(cubit: cubit, enabled: canConfigure)],
          ),
        OrgPosConfigurationFields(cubit: cubit, enabled: canConfigure),
      ],
    );
  }
}
