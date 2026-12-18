part of 'pricing_rule_v2_editor_dialog.dart';

extension _PricingRuleV2EditorDialogFields on _PricingRuleV2EditorDialogState {
  Widget _error(BuildContext context) => KeyedSubtree(
    key: _errorAnchor,
    child: _validationKey != null
        ? InlineBanner(
            messageKey: _validationKey!,
            variant: InlineBannerVariant.error,
          )
        : AppText.raw(_serverError!, color: context.ui.theme.colors.error),
  );

  List<Widget> _generalFields(BuildContext context, StateSetter update) => [
    AppTextField(
      controller: _name,
      labelKey: PricingKeys.entityName,
      enabled: !_readOnly,
    ),
    const AppText(PricingKeys.status, type: AppTextType.titleMedium),
    AppChipSelect<String>(
      options: [
        AppChipOption(
          value: 'draft',
          label: PricingKeys.ruleDraft.tr(context: context),
        ),
        AppChipOption(
          value: 'active',
          label: PricingKeys.active.tr(context: context),
        ),
        AppChipOption(
          value: 'disabled',
          label: PricingKeys.inactive.tr(context: context),
        ),
      ],
      selected: {_status},
      multiple: false,
      enabled: !_readOnly,
      onChanged: (values) =>
          update(() => _status = values.firstOrNull ?? _status),
    ),
    AppTextField(
      controller: _priority,
      labelKey: PricingKeys.priority,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9-]'))],
      enabled: !_readOnly,
    ),
    const AppText(PricingKeys.rulePriorityHint, type: AppTextType.bodySmall),
    AppSwitch(
      value: _forced,
      labelKey: PricingKeys.ruleForced,
      onChanged: _readOnly ? null : (value) => update(() => _forced = value),
    ),
    const AppText(PricingKeys.ruleForcedHint, type: AppTextType.bodySmall),
    PricingFieldRow(
      first: AppDatePickerField(
        label: PricingKeys.ruleDateFrom,
        value: _from?.toLocal(),
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        enabled: !_readOnly,
        clearable: !_readOnly,
        onChanged: (value) => update(() {
          _from = value;
          _validationKey = null;
        }),
      ),
      second: AppDatePickerField(
        label: PricingKeys.ruleDateTo,
        value: _to?.toLocal(),
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
        enabled: !_readOnly,
        clearable: !_readOnly,
        onChanged: (value) => update(() {
          _to = value;
          _validationKey = null;
        }),
      ),
    ),
    const AppText(PricingKeys.ruleDateToHint, type: AppTextType.bodySmall),
    const AppDivider(),
    if (widget.lockedProductId != null)
      AppText.raw(
        PricingKeys.ruleAssignedProduct.tr(
          context: context,
          namedArgs: {'id': '\u2066${widget.lockedProductId}\u2069'},
        ),
      )
    else
      PricingRuleV2TargetsSection(
        repository: widget.repository,
        rule: widget.rule,
        lookups: widget.lookups,
        selected: _targets,
        readOnly: _readOnly,
        onChanged: (type, values) => update(() => _targets[type] = values),
      ),
  ];
}
