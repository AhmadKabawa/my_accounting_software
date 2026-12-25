import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_editor_fields.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_lookup_field.dart';

class PartyIdentityFields extends StatelessWidget {
  const PartyIdentityFields({
    super.key, required this.fields, required this.enabled,
    required this.onChanged,
  });
  final PartyEditorFields fields;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => FormSection(
      title: PartyKeys.baseInfo,
      children: [
        Wrap(
          spacing: context.ui.spacing.sm,
          children: [
            for (final type in PartyType.values)
              AppButton(
                type == PartyType.person
                    ? PartyKeys.personType : PartyKeys.companyType,
                variant: fields.type == type
                    ? AppButtonVariant.primary : AppButtonVariant.outlined,
                onPressed: enabled ? () {
                  fields.type = type;
                  onChanged();
                } : null,
              ),
          ],
        ),
        AppTextField(controller: fields.name, labelKey: PartyKeys.partyName,
            enabled: enabled, onChanged: (_) => onChanged()),
        FormFieldRow(children: [
          AppTextField(controller: fields.phone, labelKey: PartyKeys.phone,
              fieldWidth: AppFieldWidth.medium, enabled: enabled,
              keyboardType: TextInputType.phone, onChanged: (_) => onChanged()),
          AppTextField(controller: fields.whatsapp, labelKey: PartyKeys.whatsapp,
              fieldWidth: AppFieldWidth.medium, enabled: enabled,
              keyboardType: TextInputType.phone, onChanged: (_) => onChanged()),
        ]),
        AppTextField(controller: fields.email, labelKey: PartyKeys.email,
            enabled: enabled, keyboardType: TextInputType.emailAddress,
            onChanged: (_) => onChanged()),
        AppTextField(controller: fields.address, labelKey: PartyKeys.address,
            enabled: enabled, maxLines: 2, onChanged: (_) => onChanged()),
      ],
  );
}

class PartyRoleFields extends StatelessWidget {
  const PartyRoleFields({
    super.key, required this.fields, required this.kind,
    required this.enabled, required this.onChanged,
  });
  final PartyEditorFields fields;
  final PartyKind kind;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => FormSection(
      title: PartyKeys.roleInfo,
      children: [
        AppTextField(controller: fields.code, labelKey: PartyKeys.code,
            enabled: enabled, onChanged: (_) => onChanged()),
        if (kind == PartyKind.supplier) ...[
          AppTextField(controller: fields.company, labelKey: PartyKeys.company,
              enabled: enabled, onChanged: (_) => onChanged()),
          AppTextField(controller: fields.terms, labelKey: PartyKeys.terms,
              helperKey: PartyKeys.termsHint,
              enabled: enabled, fieldWidth: AppFieldWidth.small,
              keyboardType: TextInputType.number, onChanged: (_) => onChanged()),
        ] else
          AppTextField(
            controller: fields.credit, labelKey: PartyKeys.credit,
            helperKey: PartyKeys.creditHint,
            enabled: enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textDirection: TextDirection.ltr,
            fieldWidth: AppFieldWidth.medium, onChanged: (_) => onChanged(),
          ),
        context.ui.spacing.gap(AppSpacing.sm),
        PartyLookupField(
          key: const ValueKey('currency'),
          label: kind == PartyKind.supplier
              ? PartyKeys.defaultCurrency : PartyKeys.currency,
          kind: PartyReferenceKind.currency, selected: fields.currency,
          enabled: enabled,
          onChanged: (value) {
            fields.currency = value;
            onChanged();
          },
        ),
        if (kind == PartyKind.customer) ...[
          context.ui.spacing.gap(AppSpacing.sm),
          PartyLookupField(
            key: const ValueKey('priceList'),
            label: PartyKeys.priceList, kind: PartyReferenceKind.priceList,
            selected: fields.priceList, enabled: enabled,
            onChanged: (value) {
              fields.priceList = value;
              onChanged();
            },
          ),
        ],
      ],
  );
}
