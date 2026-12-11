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
    implements ProductSection, ProductAttributeTypeImpactSource {
  ProductAttributesSection({required this.productId, required this.api});

  final int productId;
  final IApiClient api;
  bool loading = true;
  bool failed = false;
  int? productTypeId;
  List<AttributeDefinition> definitions = const [];
  Map<int, Object?> values = const {};
  Map<int, List<AttributeOption>> options = const {};
  List<ProductOptionSetDefinition> optionSets = const [];
  List<ProductOptionValue> optionValues = const [];
  List<ProductOptionValue> _baselineOptionValues = const [];
  List<ProductOptionValue>? _submittedOptionValues;
  Map<int, Object?> _baseline = const {};
  Map<int, Object?>? _submittedValues;
  Future<void>? _loadFuture;
  int? _loadingTypeId;
  int? _baselineProductTypeId;
  bool _typeChanged = false;
  @override
  bool get isReadyForTypeChange => !loading && !failed;

  @override
  int? get productTypeIdForImpact => productTypeId;

  @override
  Set<int> get currentAttributeIdsForImpact => values.keys.toSet();

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.attributes;

  bool get _optionValuesChanged =>
      !_sameOptionValues(optionValues, _baselineOptionValues);

  bool _sameOptionValues(
    List<ProductOptionValue> left,
    List<ProductOptionValue> right,
  ) {
    if (left.length != right.length) return false;
    final a = [...left]..sort(_compareOptionValues);
    final b = [...right]..sort(_compareOptionValues);
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }

  int _compareOptionValues(ProductOptionValue a, ProductOptionValue b) {
    final set = a.optionSetId.compareTo(b.optionSetId);
    if (set != 0) return set;
    final order = a.sortOrder.compareTo(b.sortOrder);
    return order != 0 ? order : a.optionId.compareTo(b.optionId);
  }

  @override
  bool get isDirty {
    if (_typeChanged || _optionValuesChanged) return true;
    if (_baseline.isEmpty && values.isEmpty) return false;
    if (_baseline.length != values.length) return true;
    for (final entry in values.entries) {
      if (!_sameValue(entry.key, _baseline[entry.key], entry.value)) {
        return true;
      }
    }
    return false;
  }

  @override
  int get dirtyChanges {
    var count = _typeChanged ? 1 : 0;
    final keys = {..._baseline.keys, ...values.keys};
    for (final key in keys) {
      if (!_sameValue(key, _baseline[key], values[key])) count++;
    }
    if (_optionValuesChanged) {
      final setIds = {
        for (final value in _baselineOptionValues) value.optionSetId,
        for (final value in optionValues) value.optionSetId,
      };
      for (final setId in setIds) {
        final before = _baselineOptionValues
            .where((value) => value.optionSetId == setId)
            .toList();
        final after = optionValues
            .where((value) => value.optionSetId == setId)
            .toList();
        if (!_sameOptionValues(before, after)) count++;
      }
    }
    return count;
  }

  bool _sameValue(int attributeId, Object? left, Object? right) {
    final definition = definitions.where((item) => item.id == attributeId);
    if (definition.isNotEmpty && definition.first.dataType == 'json') {
      return jsonEncode(left) == jsonEncode(right);
    }
    return left == right;
  }

  Future<void> load(int typeId) {
    final current = _loadFuture;
    if (current != null && _loadingTypeId == typeId) return current;
    _loadingTypeId = typeId;
    late final Future<void> shared;
    shared = _load(typeId).whenComplete(() {
      if (identical(_loadFuture, shared)) {
        _loadFuture = null;
        _loadingTypeId = null;
      }
    });
    _loadFuture = shared;
    return shared;
  }

  Future<void> _load(int typeId) async {
    _baselineProductTypeId ??= typeId > 0 ? typeId : null;
    _typeChanged =
        _baselineProductTypeId != null && typeId != _baselineProductTypeId;
    productTypeId = typeId;
    failed = false;
    if (typeId <= 0) {
      loading = false;
      definitions = const [];
      values = const {};
      options = const {};
      optionSets = const [];
      optionValues = const [];
      _baselineOptionValues = const [];
      _baseline = const {};
      notifyListeners();
      return;
    }
    loading = true;
    definitions = const [];
    values = const {};
    options = const {};
    optionSets = const [];
    optionValues = const [];
    _baselineOptionValues = const [];
    _baseline = const {};
    notifyListeners();
    List<Map<String, dynamic>> optionSetDefinitionRows = const [];
    final definitionsResult = await api.get<List<Map<String, dynamic>>>(
      const AppEndpoint('/rest/v1/v_product_type_attribute_defs'),
      queryParameters: {
        'select': '*',
        'product_type_id': 'eq.$typeId',
        'is_active': 'eq.true',
        'order': 'sort_order.asc,item_id.asc',
      },
      fromJsonList: (rows) => rows
          .map((row) => row as Map<String, dynamic>)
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
      success: (rows) {
        definitions = rows
            .where((row) => row['kind'] == null || row['kind'] == 'attribute')
            .map((row) => AttributeDefinition(
                  id: int.tryParse('${row['item_id']}') ?? 0,
                  name: '${row['name'] ?? ''}',
                  code: '${row['code'] ?? ''}',
                  dataType: '${row['data_type'] ?? 'text'}',
                  isRequired: row['is_required'] == true,
                  optionSetId: int.tryParse('${row['option_set_id']}'),
                ))
            .where((item) => item.id > 0)
            .toList(growable: false);
        optionSetDefinitionRows = rows
            .where((row) => row['kind'] == 'option_set')
            .toList(growable: false);
      },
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
          if (row['kind'] != null && row['kind'] != 'attribute') continue;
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

    final optionValuesResult = await api.get<List<Map<String, dynamic>>>(
      const AppEndpoint('/rest/v1/product_option_values'),
      queryParameters: {
        'select': 'product_id,option_set_id,option_id,sort_order',
        'product_id': 'eq.$productId',
        'order': 'option_set_id.asc,sort_order.asc,option_id.asc',
      },
      fromJsonList: (rows) => rows
          .map((row) => row as Map<String, dynamic>)
          .toList(growable: false),
      requiresAuth: true,
    );
    optionValuesResult.when(
      success: (rows) {
        optionValues = [
          for (final row in rows)
            if (int.tryParse('${row['option_set_id']}') != null &&
                int.tryParse('${row['option_id']}') != null)
              ProductOptionValue(
                optionSetId: int.parse('${row['option_set_id']}'),
                optionId: int.parse('${row['option_id']}'),
                sortOrder: int.tryParse('${row['sort_order']}') ?? 0,
              ),
        ];
      },
      failure: (_) => failed = true,
    );
    if (failed) {
      loading = false;
      notifyListeners();
      return;
    }

    final productOptionSetIds = <int>{
      for (final row in optionSetDefinitionRows)
        if (int.tryParse('${row['option_set_id'] ?? row['item_id']}') != null)
          int.parse('${row['option_set_id'] ?? row['item_id']}'),
      for (final value in optionValues) value.optionSetId,
    };
    final allOptionSetIds = <int>{
      ...productOptionSetIds,
      for (final definition in definitions)
        if (definition.optionSetId != null) definition.optionSetId!,
    };

    final optionSetMetadata = <int, Map<String, dynamic>>{};
    if (productOptionSetIds.isNotEmpty) {
      final result = await api.get<List<Map<String, dynamic>>>(
        const AppEndpoint('/rest/v1/option_sets'),
        queryParameters: {
          'select': 'id,name,selection_type,is_active',
          'id': 'in.(${productOptionSetIds.join(',')})',
          'order': 'id.asc',
        },
        fromJsonList: (rows) => rows
            .map((row) => row as Map<String, dynamic>)
            .toList(growable: false),
        requiresAuth: true,
      );
      result.when(
        success: (rows) {
          for (final row in rows) {
            final id = int.tryParse('${row['id']}');
            if (id != null) optionSetMetadata[id] = row;
          }
        },
        failure: (_) => failed = true,
      );
    }
    if (failed) {
      loading = false;
      notifyListeners();
      return;
    }

    final nextOptions = <int, List<AttributeOption>>{};
    final allOptions = <int, List<AttributeOption>>{};
    if (allOptionSetIds.isNotEmpty) {
      final result = await api.get<List<Map<String, dynamic>>>(
        const AppEndpoint('/rest/v1/options'),
        queryParameters: {
          'select': 'id,name,option_set_id,sort_order,is_active',
          'option_set_id': 'in.(${allOptionSetIds.join(',')})',
          'order': 'sort_order.asc,name.asc,id.asc',
        },
        fromJsonList: (rows) => rows
            .map((row) => row as Map<String, dynamic>)
            .toList(growable: false),
        requiresAuth: true,
      );
      result.when(
        success: (rows) {
          for (final row in rows) {
            final setId = int.tryParse('${row['option_set_id']}');
            final optionId = int.tryParse('${row['id']}');
            if (setId == null || optionId == null) continue;
            final option = AttributeOption(
              id: optionId,
              name: '${row['name'] ?? ''}',
              sortOrder: int.tryParse('${row['sort_order']}') ?? 0,
              isActive: row['is_active'] == true,
            );
            allOptions.putIfAbsent(setId, () => []).add(option);
            if (option.isActive) {
              nextOptions.putIfAbsent(setId, () => []).add(option);
            }
          }
        },
        failure: (_) => failed = true,
      );
    }
    options = nextOptions;
    optionSets = [
      for (final row in optionSetDefinitionRows)
        if (int.tryParse('${row['option_set_id'] ?? row['item_id']}') != null)
          ProductOptionSetDefinition(
            id: int.parse('${row['option_set_id'] ?? row['item_id']}'),
            name: '${optionSetMetadata[int.parse('${row['option_set_id'] ?? row['item_id']}')]?['name'] ?? row['name'] ?? ''}',
            selectionType: '${optionSetMetadata[int.parse('${row['option_set_id'] ?? row['item_id']}')]?['selection_type'] ?? 'single'}',
            isRequired: row['is_required'] == true,
            sortOrder: int.tryParse('${row['sort_order']}') ?? 0,
            options: List.unmodifiable(allOptions[int.parse('${row['option_set_id'] ?? row['item_id']}')] ?? const []),
          ),
    ];
    optionSets.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    _baselineOptionValues = List.unmodifiable(optionValues);
    if (failed) {
      loading = false;
      notifyListeners();
      return;
    }
    loading = false;
    notifyListeners();
  }

  Future<int?> countValuesRemovedByTypeChange(int nextProductTypeId) async {
    final results = await Future.wait([
      api.get<List<Map<String, dynamic>>>(
        const AppEndpoint('/rest/v1/v_product_type_attribute_defs'),
        queryParameters: {
          'select': 'item_id,kind,option_set_id',
          'product_type_id': 'eq.$nextProductTypeId',
          'is_active': 'eq.true',
        },
        fromJsonList: (rows) => rows.map((row) => row as Map<String, dynamic>).toList(growable: false),
        requiresAuth: true,
      ),
      api.get<List<Map<String, dynamic>>>(
        const AppEndpoint('/rest/v1/v_product_attributes'),
        queryParameters: {'select': 'item_id,kind', 'product_id': 'eq.$productId'},
        fromJsonList: (rows) => rows.map((row) => row as Map<String, dynamic>).toList(growable: false),
        requiresAuth: true,
      ),
      api.get<List<Map<String, dynamic>>>(
        const AppEndpoint('/rest/v1/product_option_values'),
        queryParameters: {'select': 'option_set_id,option_id', 'product_id': 'eq.$productId'},
        fromJsonList: (rows) => rows.map((row) => row as Map<String, dynamic>).toList(growable: false),
        requiresAuth: true,
      ),
    ]);
    List<Map<String, dynamic>>? nextDefinitions;
    List<Map<String, dynamic>>? persistedAttributes;
    List<Map<String, dynamic>>? persistedOptions;
    results[0].when(success: (rows) => nextDefinitions = rows, failure: (_) => nextDefinitions = null);
    results[1].when(success: (rows) => persistedAttributes = rows, failure: (_) => persistedAttributes = null);
    results[2].when(success: (rows) => persistedOptions = rows, failure: (_) => persistedOptions = null);
    if (nextDefinitions == null || persistedAttributes == null || persistedOptions == null) return null;
    final allowedAttributeIds = <int>{
      for (final row in nextDefinitions!)
        if ((row['kind'] == null || row['kind'] == 'attribute') &&
            (int.tryParse('${row['item_id']}') ?? 0) > 0)
          int.parse('${row['item_id']}'),
    };
    final allowedOptionSetIds = <int>{
      for (final row in nextDefinitions!)
        if (row['kind'] == 'option_set' &&
            (int.tryParse('${row['option_set_id'] ?? row['item_id']}') ?? 0) > 0)
          int.parse('${row['option_set_id'] ?? row['item_id']}'),
    };
    final currentAttributeIds = <int>{
      ...values.keys,
      for (final row in persistedAttributes!)
        if ((row['kind'] == null || row['kind'] == 'attribute') &&
            (int.tryParse('${row['item_id']}') ?? 0) > 0)
          int.parse('${row['item_id']}'),
    };
    final currentOptionValues = <String>{
      for (final value in optionValues) '${value.optionSetId}:${value.optionId}',
      for (final row in persistedOptions!)
        if (int.tryParse('${row['option_set_id']}') != null &&
            int.tryParse('${row['option_id']}') != null)
          '${row['option_set_id']}:${row['option_id']}',
    };
    return currentAttributeIds.difference(allowedAttributeIds).length +
        currentOptionValues.where((value) {
          final setId = int.tryParse(value.split(':').first);
          return setId == null || !allowedOptionSetIds.contains(setId);
        }).length;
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
    final parts = text.split('-');
    if (parts.length != 3 || parts[0].length != 4 ||
        parts[1].length != 2 || parts[2].length != 2) {
      return false;
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return false;
    final parsed = DateTime(year, month, day);
    return parsed.year == year && parsed.month == month && parsed.day == day;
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

  void updateOptionSet(int optionSetId, List<int> optionIds) {
    final definition = optionSets.where((item) => item.id == optionSetId);
    if (definition.isEmpty) return;
    final uniqueIds = optionIds.toSet().toList(growable: false);
    final selected = definition.first.selectionType == 'single'
        ? uniqueIds.take(1).toList(growable: false)
        : uniqueIds;
    final next = optionValues
        .where((value) => value.optionSetId != optionSetId)
        .toList();
    for (var index = 0; index < selected.length; index++) {
      next.add(
        ProductOptionValue(
          optionSetId: optionSetId,
          optionId: selected[index],
          sortOrder: index,
        ),
      );
    }
    next.sort(_compareOptionValues);
    optionValues = List.unmodifiable(next);
    notifyListeners();
  }

  List<int> selectedOptionIds(int optionSetId) {
    final selected = optionValues
        .where((value) => value.optionSetId == optionSetId)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return selected.map((value) => value.optionId).toList(growable: false);
  }

  @override
  List<SectionIssue> validate() {
    final issues = <SectionIssue>[];
    if (loading || failed) {
      return [
        SectionIssue(
          sectionKey: ProductSectionKey.attributes,
          messageKey: ProductAttributesKeys.loadFailed,
        ),
      ];
    }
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
      if (definition.dataType == 'json' && value != null) {
        try {
          final decoded = value is String ? jsonDecode(value) : value;
          if (decoded is! Map && decoded is! List) {
            throw const FormatException('JSON attribute must be an object or array.');
          }
        } on FormatException {
          issues.add(
            SectionIssue(
              sectionKey: ProductSectionKey.attributes,
              fieldKey: definition.code,
              messageKey: ProductAttributesKeys.invalidJson,
            ),
          );
        }
      }
    }
    for (final definition in optionSets) {
      if (definition.isRequired &&
          !optionValues.any((value) => value.optionSetId == definition.id)) {
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.attributes,
            fieldKey: 'option_set:${definition.id}',
            messageKey: ProductAttributesKeys.requiredValue,
          ),
        );
      }
    }
    return issues;
  }

  @override
  Map<String, Object?> buildPayload() {
    if (loading || failed) {
      throw StateError('Cannot save attributes while source data is unavailable.');
    }
    _submittedValues = Map<int, Object?>.from(values);
    _submittedOptionValues = List.unmodifiable(optionValues);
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
          entry['value_json'] = value is String ? jsonDecode(value) : value;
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
    final payload = <String, Object?>{'attributes': attributes};
    if (_optionValuesChanged) {
      payload['option_values'] = [
        for (final value in optionValues)
          {
            'option_set_id': value.optionSetId,
            'option_id': value.optionId,
            'sort_order': value.sortOrder,
          },
      ];
    }
    return payload;
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    _baseline = Map<int, Object?>.from(_submittedValues ?? values);
    _baselineOptionValues = List.unmodifiable(_submittedOptionValues ?? optionValues);
    _baselineProductTypeId = productTypeId;
    _typeChanged = false;
    _submittedValues = null;
    _submittedOptionValues = null;
    notifyListeners();
  }

  @override
  void discard() {
    _submittedValues = null;
    _submittedOptionValues = null;
    values = Map<int, Object?>.from(_baseline);
    optionValues = List.unmodifiable(_baselineOptionValues);
    _typeChanged = false;
    notifyListeners();
  }
}
