import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/sections/attribute_value_models.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';


class ProductAttributesSection extends ChangeNotifier
    implements ProductSection {
  ProductAttributesSection({required this.productId, required this.api});

  final int productId;
  final IApiClient api;
  bool loading = true;
  bool failed = false;
  int? productTypeId;
  List<AttributeDefinition> definitions = const [];
  Map<int, Object?> values = const {};
  Map<int, List<AttributeOption>> options = const {};
  Map<int, Object?> _baseline = const {};
  Map<int, Object?>? _submittedValues;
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
    failed = false;
    if (typeId <= 0) {
      loading = false;
      definitions = const [];
      values = const {};
      options = const {};
      _baseline = const {};
      notifyListeners();
      return;
    }
    loading = true;
    definitions = const [];
    values = const {};
    options = const {};
    _baseline = const {};
    notifyListeners();
    final definitionsResult = await api.get<List<AttributeDefinition>>(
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
            return AttributeDefinition(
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

    final definitionsById = {
      for (final definition in definitions) definition.id: definition,
    };
    final loadedValues = <int, Object?>{};
    valuesResult.when(
      success: (rows) {
        for (final row in rows) {
          if (row['kind'] != 'attribute') continue;
          final id = int.tryParse('${row['item_id']}');
          final definition = id == null ? null : definitionsById[id];
          if (id == null || definition == null) continue;
          final optionId = int.tryParse('${row['option_id']}');
          if (optionId != null) {
            loadedValues[id] = optionId;
            continue;
          }

          final rawValue = row['display_value'] ?? row['value'];
          if (rawValue == null) continue;
          try {
            loadedValues[id] = _decodeStoredValue(definition, rawValue);
          } on FormatException {
            // Do not allow an unparseable stored value to be silently
            // converted to a different value when the user saves the form.
            failed = true;
            break;
          }
        }
      },
      failure: (_) => failed = true,
    );
    if (failed) {
      loading = false;
      notifyListeners();
      return;
    }

    values = loadedValues;
    _baseline = Map<int, Object?>.from(loadedValues);
    final optionSetIds = {
      for (final definition in definitions)
        if (definition.dataType == 'option' && definition.optionSetId != null)
          definition.optionSetId!,
    };
    final nextOptions = <int, List<AttributeOption>>{};
    for (final optionSetId in optionSetIds) {
      final result = await api.get<List<AttributeOption>>(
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
              return AttributeOption(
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

  num? _parseNumber(Object value) {
    if (value is num) return value;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    final commaCount = ','.allMatches(text).length;
    if (commaCount > 0) {
      if (commaCount != 1 || text.contains('.')) return null;
      return num.tryParse(text.replaceFirst(',', '.'));
    }
    return num.tryParse(text);
  }

  bool _isValidDateOnly(Object value) {
    final text = value.toString().trim();
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}
    switch (definition.dataType) {
      case 'boolean':
        if (rawValue is bool) return rawValue;
        if (rawValue is String) {
          switch (rawValue.trim().toLowerCase()) {
            case 'true':
            case 't':
            case '1':
              return true;
            case 'false':
            case 'f':
            case '0':
              return false;
          }
        }
        throw const FormatException('Invalid stored boolean attribute.');
      case 'number':
        final parsed = _parseNumber(rawValue);
        if (parsed != null) return parsed;
        throw const FormatException('Invalid stored numeric attribute.');
      case 'json':
        if (rawValue is String) return jsonDecode(rawValue);
        return rawValue;
      case 'date':
        if (_isValidDateOnly(rawValue)) return rawValue.toString();
        throw const FormatException('Invalid stored date attribute.');
      default:
        return rawValue;
    }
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
  List<SectionIssue> validate() {
    final issues = <SectionIssue>[];
    for (final definition in definitions) {
      final value = values[definition.id];
      if (definition.isRequired &&
          (value == null ||
              (value is String && value.trim().isEmpty))) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.attributes,
            fieldKey: definition.code,
            messageKey: ProductAttributesKeys.requiredValue,
          ),
        );
      }
      if (definition.dataType == 'number' &&
          value != null &&
          _parseNumber(value) == null) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.attributes,
            fieldKey: definition.code,
            messageKey: ProductAttributesKeys.invalidNumber,
          ),
        );
      }
      if (definition.dataType == 'date' &&
          value != null &&
          !_isValidDateOnly(value)) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.attributes,
            fieldKey: definition.code,
            messageKey: ProductAttributesKeys.invalidDate,
          ),
        );
      }
    }
    return issues;
  }

  @override
  Map<String, Object?> buildPayload() {
    _submittedValues = Map<int, Object?>.from(values);
    final attributes = <Map<String, Object?>>[];
    for (final definition in definitions) {
      final value = values[definition.id];
      if (value == null) continue;
      final entry = <String, Object?>{'attribute_id': definition.id};
      switch (definition.dataType) {
        case 'number':
          final parsed = _parseNumber(value);
          if (parsed != null) entry['value_number'] = parsed;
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
          if (optionId != null) entry['option_id'] = optionId;
          break;
        default:
          entry['value_text'] = '$value';
      }
      if (entry.length > 1) attributes.add(entry);
    }
    // product_option_values is a separate product-level relation managed by
    // its own workflow. Sending a derived list invokes the backend's
    // full-replacement contract and can delete values this section never loaded.
    return {'attributes': attributes};
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    _baseline = Map<int, Object?>.from(_submittedValues ?? values);
    _submittedValues = null;
    notifyListeners();
  }

  @override
  void discard() {
    _submittedValues = null;
    values = Map<int, Object?>.from(_baseline);
    notifyListeners();
  }
}
).hasMatch(text)) return false;
    final parsed = DateTime.tryParse(text);
    return parsed != null &&
        parsed.year.toString().padLeft(4, '0') == text.substring(0, 4) &&
        parsed.month.toString().padLeft(2, '0') == text.substring(5, 7) &&
        parsed.day.toString().padLeft(2, '0') == text.substring(8, 10);
  }

  Object _decodeStoredValue(AttributeDefinition definition, Object rawValue) {
    switch (definition.dataType) {
      case 'boolean':
        if (rawValue is bool) return rawValue;
        if (rawValue is String) {
          switch (rawValue.trim().toLowerCase()) {
            case 'true':
            case 't':
            case '1':
              return true;
            case 'false':
            case 'f':
            case '0':
              return false;
          }
        }
        throw const FormatException('Invalid stored boolean attribute.');
      case 'number':
        if (rawValue is num) return rawValue;
        final parsed = num.tryParse(rawValue.toString().trim());
        if (parsed != null) return parsed;
        throw const FormatException('Invalid stored numeric attribute.');
      case 'json':
        if (rawValue is String) return jsonDecode(rawValue);
        return rawValue;
      case 'date':
        return rawValue.toString();
      default:
        return rawValue;
    }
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
  List<SectionIssue> validate() {
    final issues = <SectionIssue>[];
    for (final definition in definitions) {
      final value = values[definition.id];
      if (definition.isRequired &&
          (value == null ||
              (value is String && value.trim().isEmpty))) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.attributes,
            fieldKey: definition.code,
            messageKey: ProductAttributesKeys.requiredValue,
          ),
        );
      }
      if (definition.dataType == 'number' &&
          value != null &&
          num.tryParse(value.toString().trim()) == null) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.attributes,
            fieldKey: definition.code,
            messageKey: ProductAttributesKeys.invalidNumber,
          ),
        );
      }
    }
    return issues;
  }

  @override
  Map<String, Object?> buildPayload() {
    _submittedValues = Map<int, Object?>.from(values);
    final attributes = <Map<String, Object?>>[];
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
          if (optionId != null) entry['option_id'] = optionId;
          break;
        default:
          entry['value_text'] = '$value';
      }
      if (entry.length > 1) attributes.add(entry);
    }
    // product_option_values is a separate product-level relation managed by
    // its own workflow. Sending a derived list invokes the backend's
    // full-replacement contract and can delete values this section never loaded.
    return {'attributes': attributes};
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    _baseline = Map<int, Object?>.from(_submittedValues ?? values);
    _submittedValues = null;
    notifyListeners();
  }

  @override
  void discard() {
    _submittedValues = null;
    values = Map<int, Object?>.from(_baseline);
    notifyListeners();
  }
}
