import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_attribute_values_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_option_set_editor.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/product_details_header_access.dart';

class TypeAttributesBlock extends StatefulWidget {
  const TypeAttributesBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<TypeAttributesBlock> createState() => _TypeAttributesBlockState();
}

class _TypeAttributesBlockState extends State<TypeAttributesBlock> {
  late final ProductAttributesSection _section =
      widget.scope.ensure(
            ProductSectionKey.attributes,
            () => ProductAttributesSection(
              productId: widget.scope.productId ?? 0,
              api: sl<IApiClient>(),
            ),
          )
          as ProductAttributesSection;
  late final ProductHeaderSection _header = ensureProductDetailsHeader(
    widget.scope,
  );
  StreamSubscription<ProductHeaderState>? _headerSubscription;
  final Map<int, TextEditingController> _controllers = {};
  final Map<int, FocusNode> _focusNodes = {};

  @override
  void initState() {
    super.initState();
    _section.addListener(_onSectionChanged);
    widget.scope.countAttributeValuesToDelete =
        (_, nextTypeId) => _section.countValuesRemovedByTypeChange(nextTypeId);
    _headerSubscription = _header.stream.listen(_onHeaderChanged);
    _onHeaderChanged(_header.state);
  }

  void _onHeaderChanged(ProductHeaderState state) {
    if (state.productTypeId > 0 &&
        state.productTypeId != _section.productTypeId) {
      unawaited(_section.load(state.productTypeId));
    }
  }

  void _onSectionChanged() {
    if (mounted) setState(() {});
  }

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

  @override
  Widget build(BuildContext context) {
    if (_section.loading) return const AppSkeleton.tableRow(columns: 2);
    if (_section.failed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InlineBanner(
            messageKey: ProductAttributesKeys.loadFailed,
            variant: InlineBannerVariant.error,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              TemplateKeys.retry,
              variant: AppButtonVariant.text,
              onPressed: _section.productTypeId == null
                  ? null
                  : () => _section.load(_section.productTypeId!),
            ),
          ),
        ],
      );
    }
    if (_section.definitions.isEmpty && _section.optionSets.isEmpty) {
      return const AppEmptyState(
        icon: AppIcons.info,
        titleKey: ProductAttributesKeys.attributesTitle,
        descriptionKey: ProductAttributesKeys.attributesDescription,
        compact: true,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final definition in _section.definitions) ...[
          KeyedSubtree(
            key: widget.scope.navigationTargetKey('attribute:${definition.id}'),
            child: _field(context, definition),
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

  Widget _field(BuildContext context, AttributeDefinition definition) {
    final enabled = !widget.scope.readOnly;
    switch (definition.dataType) {
      case 'boolean':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.raw(definition.name, type: AppTextType.labelMedium),
            AppSwitch(
              value: _section.values[definition.id] == true,
              semanticsKey: ProductAttributesKeys.attributesTitle,
              onChanged: enabled
                  ? (value) => _section.update(definition.id, value)
                  : null,
            ),
          ],
        );
      case 'option':
        final options =
            _section.options[definition.optionSetId] ??
            const <AttributeOption>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.raw(definition.name, type: AppTextType.labelMedium),
            SizedBox(height: context.ui.spacing.xs),
            // Option rows are loaded for this definition's option_set_id;
            // they are not global CatalogLookupKind records.
            CatalogEntityPickerCubitField<int>(
              key: ValueKey('attribute-option-set-${definition.optionSetId}'),
              options: [
                for (final option in options)
                  AppEntityOption<int>(
                    value: option.id,
                    label: option.name,
                  ),
              ],
              selected: _section.values[definition.id] is int
                  ? [_section.values[definition.id] as int]
                  : const <int>[],
              enabled: enabled,
              readOnly: !enabled,
              clearable: !definition.isRequired,
              onChanged: (values) => _section.update(
                definition.id,
                values.isEmpty ? null : values.first,
              ),
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.raw(definition.name, type: AppTextType.labelMedium),
            SizedBox(height: context.ui.spacing.xs),
            AppTextField(
              controller: _controller(definition),
              focusNode: _focusNodes[definition.id],
              enabled: enabled,
              readOnly: widget.scope.readOnly,
              labelKey: ProductAttributesKeys.attributesTitle,
              hideLabel: true,
              keyboardType: definition.dataType == 'number'
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : definition.dataType == 'date'
                  ? TextInputType.datetime
                  : TextInputType.text,
              inputFormatters: definition.dataType == 'number'
                  ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,-]'))]
                  : null,
              maxLines: definition.dataType == 'json' ? 8 : definition.dataType == 'text' ? 3 : 1,
              onChanged: (value) {
                if (value.isEmpty) {
                  _section.update(definition.id, null);
                  return;
                }
                if (definition.dataType == 'json') {
                  try {
                    _section.update(definition.id, jsonDecode(value));
                  } on FormatException {
                    _section.update(definition.id, value);
                  }
                  return;
                }
                _section.update(definition.id, value);
              },
            ),
          ],
        );
    }
  }

  @override
  void dispose() {
    _headerSubscription?.cancel();
    _section.removeListener(_onSectionChanged);
    widget.scope.countAttributeValuesToDelete = null;
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final focusNode in _focusNodes.values) {
      focusNode.dispose();
    }
    super.dispose();
  }
}
