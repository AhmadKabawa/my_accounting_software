import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class _AttributeDefinition {
  const _AttributeDefinition({
    required this.id,
    required this.name,
    required this.code,
    required this.dataType,
    required this.isRequired,
    required this.optionSetId,
  });

  final int id;
  final String name;
  final String code;
  final String dataType;
  final bool isRequired;
  final int? optionSetId;
}

class _AttributeOption {
  const _AttributeOption({required this.id, required this.name});

  final int id;
  final String name;
}

class _ProductAttributesSection extends ChangeNotifier
    implements ProductSection {
  _ProductAttributesSection({required this.productId, required this.api});

  final int productId;
  final IApiClient api;
  bool loading = true;
  bool failed = false;
  int? productTypeId;
  List<_AttributeDefinition> definitions = const [];
  Map<int, Object?> values = const {};
  Map<int, List<_AttributeOption>> options = const {};
  Map<int, Object?> _baseline = const {};

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.attributes;

  @override
  bool get isDirty {
    if (_baseline.isEmpty && values.isEmpty) return false;
    if (_baseline.length != values.length) return true;
    for (final entry in values.entries) {
      if (_baseline[entry.key] != entry.value) return true;
    }
    return false;
  }

  @override
  int get dirtyChanges {
    var count = 0;
    final keys = {..._baseline.keys, ...values.keys};
    for (final key in keys) {
      if (_baseline[key] != values[key]) count++;
    }
    return count;
  }

  Future<void> load(int typeId) async {
    productTypeId = typeId;
    loading = true;
    failed = false;
    notifyListeners();

    final definitionsResult = await api.get<List<_AttributeDefinition>>(
      const AppEndpoint('/rest/v1/v_product_type_attribute_defs'),
      queryParameters: {
        'select': '*',
        'product_type_id': 'eq.$typeId',
        'is_active': 'eq.true',
        'order': 'sort_order.asc,item_id.asc',
      },
      fromJsonList: (rows) => rows
          .map((row) {
            final map = row as Map<String, dynamic>;
            final id = int.tryParse('${map['item_id']}') ?? 0;
            return _AttributeDefinition(
              id: id,
              name: '${map['name'] ?? ''}',
              code: '${map['code'] ?? ''}',
              dataType: '${map['data_type'] ?? 'text'}',
              isRequired: map['is_required'] == true,
              optionSetId: int.tryParse('${map['option_set_id']}'),
            );
          })
          .where((item) => item.id > 0)
          .toList(growable: false),
      requiresAuth: true,
    );

    final valuesResult = await api.get<List<Map<String, dynamic>>>(
      const AppEndpoint('/rest/v1/v_product_attributes'),
      queryParameters: {'select': '*', 'product_id': 'eq.$productId'},
      fromJsonList: (rows) => rows
          .map((row) => row as Map<String, dynamic>)
          .toList(growable: false),
      requiresAuth: true,
    );

    definitionsResult.when(
      success: (loaded) => definitions = loaded,
      failure: (_) => failed = true,
    );
    if (failed) {
      loading = false;
      notifyListeners();
      return;
    }

    final loadedValues = <int, Object?>{};
    valuesResult.when(
      success: (rows) {
        for (final row in rows) {
          if (row['kind'] != 'attribute') continue;
          final id = int.tryParse('${row['item_id']}');
          if (id == null) continue;
          final optionId = int.tryParse('${row['option_id']}');
          loadedValues[id] =
              optionId ?? row['display_value'] ?? row['value'] ?? null;
        }
      },
      failure: (_) => failed = true,
    );
    values = loadedValues;
    _baseline = Map<int, Object?>.from(loadedValues);

    final optionSetIds = {
      for (final definition in definitions)
        if (definition.dataType == 'option' && definition.optionSetId != null)
          definition.optionSetId!,
    };
    final nextOptions = <int, List<_AttributeOption>>{};
    for (final optionSetId in optionSetIds) {
      final result = await api.get<List<_AttributeOption>>(
        const AppEndpoint('/rest/v1/options'),
        queryParameters: {
          'select': 'id,name',
          'option_set_id': 'eq.$optionSetId',
          'is_active': 'eq.true',
          'order': 'sort_order.asc,name.asc',
        },
        fromJsonList: (rows) => rows
            .map((row) {
              final map = row as Map<String, dynamic>;
              return _AttributeOption(
                id: int.tryParse('${map['id']}') ?? 0,
                name: '${map['name'] ?? ''}',
              );
            })
            .where((item) => item.id > 0)
            .toList(growable: false),
        requiresAuth: true,
      );
      result.when(
        success: (loaded) => nextOptions[optionSetId] = loaded,
        failure: (_) => failed = true,
      );
    }
    options = nextOptions;
    loading = false;
    notifyListeners();
  }

  void update(int attributeId, Object? value) {
    final next = <int, Object?>{...values};
    if (value == null || (value is String && value.isEmpty)) {
      next.remove(attributeId);
    } else {
      next[attributeId] = value;
    }
    values = next;
    notifyListeners();
  }

  @override
  List<SectionIssue> validate() => [
    for (final definition in definitions)
      if (definition.isRequired &&
          (values[definition.id] == null ||
              (values[definition.id] is String &&
                  (values[definition.id] as String).trim().isEmpty)))
        SectionIssue(
          sectionKey: ProductSectionKey.attributes,
          fieldKey: definition.code,
          messageKey: ProductAttributesKeys.requiredValue,
        ),
  ];

  @override
  Map<String, Object?> buildPayload() {
    final attributes = <Map<String, Object?>>[];
    final optionValues = <Map<String, Object?>>[];
    for (final definition in definitions) {
      final value = values[definition.id];
      if (value == null) continue;
      final entry = <String, Object?>{'attribute_id': definition.id};
      switch (definition.dataType) {
        case 'number':
          entry['value_number'] = num.tryParse('$value');
          break;
        case 'boolean':
          entry['value_boolean'] = value == true;
          break;
        case 'date':
          entry['value_date'] = '$value';
          break;
        case 'json':
          entry['value_json'] = value;
          break;
        case 'option':
          final optionId = value is int ? value : int.tryParse('$value');
          if (optionId != null) {
            entry['option_id'] = optionId;
            if (definition.optionSetId != null) {
              optionValues.add({
                'option_set_id': definition.optionSetId,
                'option_id': optionId,
                'sort_order': 0,
              });
            }
          }
          break;
        default:
          entry['value_text'] = '$value';
      }
      if (entry.length > 1) attributes.add(entry);
    }
    return {'attributes': attributes, 'option_values': optionValues};
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    _baseline = Map<int, Object?>.from(values);
    notifyListeners();
  }

  @override
  void discard() {
    values = Map<int, Object?>.from(_baseline);
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}

class TypeAttributesBlock extends StatefulWidget {
  const TypeAttributesBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<TypeAttributesBlock> createState() => _TypeAttributesBlockState();
}

class _TypeAttributesBlockState extends State<TypeAttributesBlock> {
  late final _ProductAttributesSection _section =
      widget.scope.ensure(
            ProductSectionKey.attributes,
            () => _ProductAttributesSection(
              productId: widget.scope.productId ?? 0,
              api: sl<IApiClient>(),
            ),
          )
          as _ProductAttributesSection;
  late final ProductHeaderSection _header = BasicSections.ensure(
    widget.scope,
  ).header;
  StreamSubscription<ProductHeaderState>? _headerSubscription;
  final Map<int, TextEditingController> _controllers = {};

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
    if (!mounted) return;
    setState(() {});
  }

  TextEditingController _controller(_AttributeDefinition definition) {
    final controller = _controllers.putIfAbsent(
      definition.id,
      TextEditingController.new,
    );
    final value = _section.values[definition.id];
    final text = value == null ? '' : '$value';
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
    if (_section.loading) {
      return const AppSkeleton.tableRow(columns: 2);
    }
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
    if (_section.definitions.isEmpty) {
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
          _field(context, definition),
          SizedBox(height: context.ui.spacing.md),
        ],
      ],
    );
  }

  Widget _field(BuildContext context, _AttributeDefinition definition) {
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
        final optionSetId = definition.optionSetId;
        final options = optionSetId == null
            ? const <_AttributeOption>[]
            : _section.options[optionSetId] ?? const <_AttributeOption>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText.raw(definition.name, type: AppTextType.labelMedium),
            SizedBox(height: context.ui.spacing.xs),
            AppChipSelect<int>(
              options: [
                for (final option in options)
                  AppChipOption(value: option.id, label: option.name),
              ],
              selected: _section.values[definition.id] is int
                  ? {_section.values[definition.id] as int}
                  : const <int>{},
              multiple: false,
              searchable: options.length > 8,
              enabled: enabled,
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
              maxLines: definition.dataType == 'text' ? 3 : 1,
              onChanged: (value) =>
                  _section.update(definition.id, value.isEmpty ? null : value),
            ),
          ],
        );
    }
  }

  @override
  void dispose() {
    _headerSubscription?.cancel();
    _section.removeListener(_onSectionChanged);
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    widget.scope.registry.unregister(ProductSectionKey.attributes);
    super.dispose();
  }
}
