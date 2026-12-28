import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_constraint.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:flutter/material.dart';

import '../domain/opening_models.dart';
import 'localization/opening_keys.dart';
import 'opening_cubit.dart';
import 'opening_draft.dart';

class OpeningFields extends StatefulWidget {
  const OpeningFields({super.key, required this.cubit, required this.data});
  final OpeningCubit cubit;
  final OpeningLookups data;

  @override
  State<OpeningFields> createState() => _OpeningFieldsState();
}

class _OpeningFieldsState extends State<OpeningFields> {
  OpeningCubit get flow => widget.cubit;
  OpeningDraft get draft => flow.draft;
  late final _amount = TextEditingController(text: draft.amount);
  late final _notes = TextEditingController(text: draft.notes);
  OpeningDraft? _shownDraft;

  @override
  void didUpdateWidget(covariant OpeningFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shownDraft != null && !identical(_shownDraft, draft)) {
      _amount.text = draft.amount;
      _notes.text = draft.notes;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _shownDraft = draft;
    final step = flow.step;
    final allowed = !flow.busy;
    final errors = flow.errors(step);
    final account = widget.data.targets
        .where((item) => item.id == draft.targetId)
        .firstOrNull;
    final currency = widget.data.currency(account?.currencyId);
    final targetLabel = switch (step) {
      OpeningStep.stock => OpeningKeys.warehouse,
      OpeningStep.cash => OpeningKeys.account,
      OpeningStep.customers => OpeningKeys.customer,
      OpeningStep.suppliers => OpeningKeys.supplier,
      OpeningStep.readiness => OpeningKeys.readiness,
    };
    return Form(
      autovalidateMode: AutovalidateMode.always,
      child: FormSection(
        children: [
          if (widget.data.targets.isEmpty)
            const AppText(OpeningKeys.emptyTargets),
          FormFieldRow(
            children: [
              OpeningPicker<int>(
                label: targetLabel,
                options: [
                  for (final target in widget.data.targets)
                    AppEntityOption(
                      value: target.id,
                      label: target.label,
                      subtitle: flow.scope.operates(target.branchId)
                          ? widget.data.currency(target.currencyId)?.code
                          : OpeningKeys.targetError.tr(context: context),
                    ),
                ],
                selected: draft.targetId,
                enabled: allowed,
                onChanged: flow.chooseTarget,
                error: errors.contains(OpeningField.target)
                    ? OpeningKeys.targetError
                    : null,
              ),
              AppDatePickerField(
                label: OpeningKeys.date,
                value: draft.date,
                fieldWidth: AppFieldWidth.medium,
                onChanged: (date) => flow.edit(
                  (draft) => draft.date = date,
                  field: OpeningField.date,
                ),
                enabled: allowed,
                clearable: true,
                isRequired: true,
                errorText: errors.contains(OpeningField.date)
                    ? OpeningKeys.requiredField.tr(context: context)
                    : null,
              ),
            ],
          ),
          if (step == OpeningStep.cash && currency != null)
            AppText.raw(
              OpeningKeys.accountCurrency.tr(
                context: context,
                namedArgs: {'currency': currency.code},
              ),
            ),
          if (step == OpeningStep.cash &&
              errors.contains(OpeningField.currency))
            const AppText(OpeningKeys.requiredField),
          if (step == OpeningStep.customers || step == OpeningStep.suppliers)
            FormFieldRow(
              children: [
                OpeningPicker<OpeningKind>(
                  label: OpeningKeys.kind,
                  selected: draft.kind,
                  enabled: allowed,
                  options: [
                    for (final kind in OpeningKind.values.where(
                      (kind) => kind.step == step,
                    ))
                      AppEntityOption(
                        value: kind,
                        label: OpeningKeys.balanceKind(
                          kind,
                        ).tr(context: context),
                      ),
                  ],
                  onChanged: (kind) => flow.edit(
                    (draft) => draft.kind = kind,
                    field: OpeningField.kind,
                  ),
                  error: errors.contains(OpeningField.kind)
                      ? OpeningKeys.requiredField
                      : null,
                ),
                OpeningPicker<int>(
                  label: OpeningKeys.currency,
                  selected: draft.currencyId,
                  enabled: allowed,
                  options: openingCurrencies(widget.data),
                  onChanged: (id) => flow.edit(
                    (draft) => draft.currencyId = id,
                    field: OpeningField.currency,
                  ),
                  error: errors.contains(OpeningField.currency)
                      ? OpeningKeys.requiredField
                      : null,
                ),
              ],
            ),
          if (step != OpeningStep.stock)
            AppMoneyInput.amount(
              controller: _amount,
              amountLabel: OpeningKeys.amount,
              enabled: allowed,
              validator: (_) => errors.contains(OpeningField.amount)
                  ? OpeningKeys.positive.tr(context: context)
                  : null,
              onAmountChanged: (text) => flow.edit(
                (draft) => draft.amount = text,
                field: OpeningField.amount,
              ),
            ),
          if (step == OpeningStep.cash)
            AppTextField(
              controller: _notes,
              labelKey: OpeningKeys.notes,
              enabled: allowed,
              onChanged: (text) => flow.edit((draft) => draft.notes = text),
            ),
        ],
      ),
    );
  }
}

List<AppEntityOption<int>> openingCurrencies(OpeningLookups data) => [
  for (final currency in data.currencies)
    AppEntityOption(value: currency.id, label: currency.code),
];

class OpeningPicker<T> extends StatelessWidget implements FormWidthAware {
  const OpeningPicker({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.enabled,
    required this.onChanged,
    this.error,
  });

  final AppKey label;
  final AppKey? error;
  final List<AppEntityOption<T>> options;
  final T? selected;
  final bool enabled;
  final ValueChanged<T?> onChanged;

  @override
  AppFieldWidth get fieldWidth => AppFieldWidth.medium;

  @override
  Widget build(BuildContext context) {
    final item = selected;
    return CoreEntityPickerField<T>(
      options: options,
      fieldWidth: fieldWidth,
      isRequired: true,
      label: label.tr(context: context),
      selected: item == null ? const [] : [item],
      enabled: enabled,
      errorText: error?.tr(context: context),
      onChanged: (values) => onChanged(values.singleOrNull),
    );
  }
}
