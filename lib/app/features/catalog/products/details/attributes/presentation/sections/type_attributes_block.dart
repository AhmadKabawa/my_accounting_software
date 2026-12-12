import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/repositories/product_attributes_repository.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_attribute_values_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_option_set_editor.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/product_attribute_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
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
              repository: sl<ProductAttributesRepository>(),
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
    if (_header.state.loading) {
      return const AppSkeleton.tableRow(columns: 2);
    }
    if (_header.state.productTypeId <= 0) {
      return const AppEmptyState(
        icon: AppIcons.info,
        titleKey: ProductAttributesKeys.attributesTitle,
        descriptionKey: ProductAttributesKeys.chooseProductTypeFirst,
        compact: true,
      );
    }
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
        action: _section.availableAttributes.isEmpty
            ? null
            : _availableAttributePicker(context),
        compact: true,
      );
    }
    final typeAttributes = _section.definitions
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
                if (definition.isRequired)
                  const AppIcon(AppIcons.lock),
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

  @override
  void dispose() {
    _headerSubscription?.cancel();
    _section.removeListener(_onSectionChanged);
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final focusNode in _focusNodes.values) {
      focusNode.dispose();
    }
    super.dispose();
  }
}
