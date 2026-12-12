import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/entities/product_attributes_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/repositories/product_attributes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';


class ProductAttributesSection extends ChangeNotifier
    implements ProductSection, ProductAttributeTypeImpactSource {
  ProductAttributesSection({
    required this.productId,
    required ProductAttributesRepository repository,
  }) : _repository = repository;

  final int productId;
  final ProductAttributesRepository _repository;
  bool loading = true;
  bool failed = false;
  int? productTypeId;
  List<AttributeDefinition> definitions = const [];
  List<AttributeDefinition> availableAttributes = const [];
  List<AttributeDefinition> _baselineDefinitions = const [];
  Map<int, Object?> values = const {};
  final Set<int> _manualExtraIds = {};
  final Set<int> _removedAttributeIds = {};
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
  Set<int> get currentAttributeIdsForImpact => {
    for (final definition in definitions)
      if (definition.isTypeLinked && values.containsKey(definition.id))
        definition.id,
  };

  @override
  Set<int> get currentOptionSetIdsForImpact => {
    for (final value in optionValues) value.optionSetId,
  };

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
    final previousValues = Map<int, Object?>.from(values);
    final previousDefinitions = {for (final item in definitions) item.id: item};
    _baselineProductTypeId ??= typeId > 0 ? typeId : null;
    _typeChanged =
        _baselineProductTypeId != null && typeId != _baselineProductTypeId;
    productTypeId = typeId;
    failed = false;
    if (typeId <= 0) {
      _manualExtraIds.clear();
      _removedAttributeIds.clear();
      _baselineDefinitions = const [];
      loading = false;
      definitions = const [];
      availableAttributes = const [];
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

    final result = await _repository.load(
      productId: productId,
      productTypeId: typeId,
    );
    result.fold(
      (_) => failed = true,
      (data) {
        availableAttributes = data.availableAttributes;
        _baselineDefinitions = List.unmodifiable(data.definitions);
        final nextDefinitions = <int, AttributeDefinition>{
          for (final definition in data.definitions)
            if (!_removedAttributeIds.contains(definition.id))
              definition.id: definition,
        };
        for (final id in _manualExtraIds) {
          final available = data.availableAttributes.where((item) => item.id == id);
          if (available.isNotEmpty) nextDefinitions[id] = available.first;
        }
        for (final entry in previousValues.entries) {
          if (nextDefinitions.containsKey(entry.key)) continue;
          final oldDefinition = previousDefinitions[entry.key];
          final available = data.availableAttributes.where((item) => item.id == entry.key);
          final definition = oldDefinition ?? (available.isEmpty ? null : available.first);
          if (definition != null) {
            nextDefinitions[entry.key] = AttributeDefinition(
              id: definition.id,
              name: definition.name,
              code: definition.code,
              dataType: definition.dataType,
              isRequired: false,
              optionSetId: definition.optionSetId,
              unitId: definition.unitId,
              unitLabel: definition.unitLabel,
              isTypeLinked: false,
            );
          }
        }
        definitions = nextDefinitions.values.toList(growable: false)
          ..sort((a, b) => a.name.compareTo(b.name));
        final displayedIds = definitions.map((item) => item.id).toSet();
        availableAttributes = List.unmodifiable(
          availableAttributes.where((item) => !displayedIds.contains(item.id)),
        );
        options = data.attributeOptions;
        optionSets = data.optionSets;
        optionValues = data.optionValues;
        final definitionsById = {
          for (final definition in definitions) definition.id: definition,
        };
        final loadedValues = <int, Object?>{};
        for (final entry in data.attributeValues.entries) {
          final definition = definitionsById[entry.key];
          final rawValue = entry.value;
          if (definition == null || rawValue == null) continue;
          try {
            loadedValues[entry.key] = _decodeStoredValue(
              definition,
              rawValue,
            );
          } on FormatException {
            failed = true;
            break;
          }
        }
        if (!failed) {
          values = {
            ...loadedValues,
            for (final entry in previousValues.entries)
              if (definitions.any((item) => item.id == entry.key) &&
                  !loadedValues.containsKey(entry.key))
                entry.key: entry.value,
          };
          _baseline = Map<int, Object?>.from(loadedValues);
          _baselineOptionValues = List.unmodifiable(optionValues);
        }
      },
    );
    loading = false;
    notifyListeners();
  }

  void addExtra(int id) {
    if (definitions.any((item) => item.id == id)) return;
    final matches = availableAttributes.where((item) => item.id == id);
    if (matches.isEmpty) return;
    _manualExtraIds.add(id);
    _removedAttributeIds.remove(id);
    definitions = [...definitions, matches.first]
      ..sort((a, b) => a.name.compareTo(b.name));
    final remaining = availableAttributes.where((item) => item.id != id);
    availableAttributes = List.unmodifiable(remaining);
    notifyListeners();
  }

  void removeAttribute(int id) {
    final matches = definitions.where((item) => item.id == id);
    if (matches.isEmpty ||
        (matches.first.isRequired && matches.first.isTypeLinked)) {
      return;
    }
    final definition = matches.first;
    definitions = definitions.where((item) => item.id != id).toList();
    values = Map<int, Object?>.from(values)..remove(id);
    _manualExtraIds.remove(id);
    _removedAttributeIds.add(id);
    if (!definition.isTypeLinked) {
      availableAttributes = [...availableAttributes, definition]
        ..sort((a, b) => a.name.compareTo(b.name));
    }
    notifyListeners();
  }

  Future<int?> countValuesRemovedByTypeChange(int nextProductTypeId) async {
    final result = await _repository.countValuesRemovedByTypeChange(
      productId: productId,
      nextProductTypeId: nextProductTypeId,
      currentAttributeIds: {
        for (final definition in definitions)
          if (definition.isTypeLinked && values.containsKey(definition.id))
            definition.id,
      },
      currentOptionSetIds: {
        for (final value in optionValues) value.optionSetId,
      },
    );
    return result.fold((_) => null, (count) => count);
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
    _baselineDefinitions = List.unmodifiable(definitions);
    _baselineOptionValues = List.unmodifiable(_submittedOptionValues ?? optionValues);
    _baselineProductTypeId = productTypeId;
    _typeChanged = false;
    _removedAttributeIds.clear();
    _submittedValues = null;
    _submittedOptionValues = null;
    notifyListeners();
  }

  @override
  void discard() {
    _submittedValues = null;
    _submittedOptionValues = null;
    final currentDefinitions = definitions;
    definitions = List.unmodifiable(_baselineDefinitions);
    final baselineIds = definitions.map((item) => item.id).toSet();
    availableAttributes = [
      ...availableAttributes.where((item) => !baselineIds.contains(item.id)),
      for (final definition in currentDefinitions)
        if (!baselineIds.contains(definition.id) &&
            !availableAttributes.any((item) => item.id == definition.id))
          definition,
    ]..sort((a, b) => a.name.compareTo(b.name));
    values = Map<int, Object?>.from(_baseline);
    optionValues = List.unmodifiable(_baselineOptionValues);
    _typeChanged = false;
    _removedAttributeIds.clear();
    _manualExtraIds.clear();
    notifyListeners();
  }
}
