part of 'type_attributes_block.dart';

extension _TypeAttributesBlockView on _TypeAttributesBlockState {
  TextEditingController _controller(AttributeDefinition definition) {
    final controller = _controllers.putIfAbsent(
      definition.id,
      TextEditingController.new,
    );
    final focusNode = _focusNodes.putIfAbsent(definition.id, FocusNode.new);
    if (focusNode.hasFocus) return controller;
    final value = _section.values[definition.id];
    final text = value == null
        ? ''
        : definition.dataType == 'json' && value is! String
        ? const JsonEncoder.withIndent('  ').convert(value)
        : '$value';
    if (controller.text != text) {
      controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    return controller;
  }

  Widget _buildAttributes(BuildContext context) {
    final typeAttributes =
        _section.definitions
            .where((definition) => definition.isTypeLinked)
            .toList()
          ..sort((left, right) {
            if (left.isRequired != right.isRequired) {
              return left.isRequired ? -1 : 1;
            }
            return left.name.compareTo(right.name);
          });
    final extraAttributes = _section.definitions
        .where((definition) => !definition.isTypeLinked)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_section.availableAttributes.isNotEmpty)
          _availableAttributePicker(context),
        if (typeAttributes.isNotEmpty) ...[
          AppText(
            ProductAttributesKeys.typeAttributesGroup,
            type: AppTextType.titleSmall,
          ),
          SizedBox(height: context.ui.spacing.sm),
        ],
        for (final definition in typeAttributes) ...[
          KeyedSubtree(
            key: widget.scope.navigationTargetKey('attribute:${definition.id}'),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (definition.isRequired) const AppIcon(AppIcons.lock),
                Expanded(
                  child: ProductAttributeField(
                    section: _section,
                    definition: definition,
                    controller: _controller(definition),
                    focusNode: _focusNodes[definition.id],
                    readOnly: widget.scope.readOnly,
                  ),
                ),
                if (!definition.isRequired)
                  AppButton(
                    ProductAttributesKeys.removeAttribute,
                    variant: AppButtonVariant.text,
                    onPressed: widget.scope.readOnly
                        ? null
                        : () => _section.removeAttribute(definition.id),
                  ),
              ],
            ),
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
        if (extraAttributes.isNotEmpty) ...[
          AppText(
            ProductAttributesKeys.extraAttributesGroup,
            type: AppTextType.titleSmall,
          ),
          SizedBox(height: context.ui.spacing.sm),
        ],
        for (final definition in extraAttributes) ...[
          KeyedSubtree(
            key: widget.scope.navigationTargetKey('attribute:${definition.id}'),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ProductAttributeField(
                    section: _section,
                    definition: definition,
                    controller: _controller(definition),
                    focusNode: _focusNodes[definition.id],
                    readOnly: widget.scope.readOnly,
                  ),
                ),
                AppButton(
                  ProductAttributesKeys.removeAttribute,
                  variant: AppButtonVariant.text,
                  onPressed: widget.scope.readOnly
                      ? null
                      : () => _section.removeAttribute(definition.id),
                ),
              ],
            ),
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
        for (final optionSet in _section.optionSets) ...[
          KeyedSubtree(
            key: widget.scope.navigationTargetKey('option_set:${optionSet.id}'),
            child: ProductOptionSetEditor(
              definition: optionSet,
              selectedIds: _section.selectedOptionIds(optionSet.id),
              enabled: !widget.scope.readOnly,
              onChanged: (ids) => _section.updateOptionSet(optionSet.id, ids),
            ),
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
      ],
    );
  }

  Widget _availableAttributePicker(BuildContext context) =>
      CatalogEntityPickerField<int>(
        options: [
          for (final definition in _section.availableAttributes)
            AppEntityOption<int>(
              value: definition.id,
              label: definition.name,
              code: definition.code,
            ),
        ],
        selected: const [],
        label: ProductAttributesKeys.addAttribute.tr(context: context),
        enabled: !widget.scope.readOnly,
        readOnly: widget.scope.readOnly,
        onChanged: (ids) {
          if (ids.isEmpty) return;
          final id = ids.first;
          _section.addExtra(id);
          _controllers.putIfAbsent(id, TextEditingController.new);
          _focusNodes.putIfAbsent(id, FocusNode.new);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _focusNodes[id]?.requestFocus();
          });
        },
      );
}
