import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/data/attributes_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/data/datasources/product_attributes_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/entities/product_attributes_data.dart';

class ProductAttributesRemoteDataSourceImpl
    implements ProductAttributesRemoteDataSource {
  const ProductAttributesRemoteDataSourceImpl(this._api);

  final IApiClient _api;

  Future<ApiResult<List<Map<String, dynamic>>>> _rows(
    AppEndpoint endpoint,
    Map<String, dynamic> query,
  ) => _api.get<List<Map<String, dynamic>>>(
    endpoint,
    queryParameters: query,
    fromJsonList: (rows) =>
        rows.map((row) => row as Map<String, dynamic>).toList(growable: false),
    requiresAuth: true,
  );

  ApiFailure<T>? _failure<T, R>(ApiResult<R> result) => result.when(
    success: (_) => null,
    failure: (exception) => ApiFailure<T>(exception),
  );

  @override
  Future<ApiResult<ProductAttributesData>> load({
    required int productId,
    required int productTypeId,
  }) async {
    final attributesResult = await _rows(ProductAttributesEndpoints.attributes, {
      'select':
          'id,name,code,data_type,is_required,option_set_id,unit_id,is_active',
      'is_active': 'eq.true',
      'order': 'name.asc,id.asc',
    });
    final attributesFailure =
        _failure<ProductAttributesData, List<Map<String, dynamic>>>(
          attributesResult,
        );
    if (attributesFailure != null) return attributesFailure;

    final definitionsResult =
        await _rows(ProductAttributesEndpoints.typeDefinitions, {
          'select': '*',
          'product_type_id': 'eq.$productTypeId',
          'is_active': 'eq.true',
          'order': 'sort_order.asc,item_id.asc',
        });
    final definitionsFailure =
        _failure<ProductAttributesData, List<Map<String, dynamic>>>(
          definitionsResult,
        );
    if (definitionsFailure != null) return definitionsFailure;
    final definitionRows =
        (definitionsResult as ApiSuccess<List<Map<String, dynamic>>>).data;
    final attributeRows =
        (attributesResult as ApiSuccess<List<Map<String, dynamic>>>).data;

    final valuesResult = productId <= 0
        ? const ApiSuccess<List<Map<String, dynamic>>>([])
        : await _rows(ProductAttributesEndpoints.productAttributes, {
            'select': '*',
            'product_id': 'eq.$productId',
          });
    final valuesFailure =
        _failure<ProductAttributesData, List<Map<String, dynamic>>>(
          valuesResult,
        );
    if (valuesFailure != null) return valuesFailure;

    final optionValuesResult = productId <= 0
        ? const ApiSuccess<List<Map<String, dynamic>>>([])
        : await _rows(ProductAttributesEndpoints.productOptionValues, {
            'select': 'product_id,option_set_id,option_id,sort_order',
            'product_id': 'eq.$productId',
            'order': 'option_set_id.asc,sort_order.asc,option_id.asc',
          });
    final optionValuesFailure =
        _failure<ProductAttributesData, List<Map<String, dynamic>>>(
          optionValuesResult,
        );
    if (optionValuesFailure != null) return optionValuesFailure;

    final typeAttributeRows = definitionRows.where((row) {
      final kind = row['kind'];
      return kind == null || kind == 'attribute';
    });
    final typeAttributesById = <int, Map<String, dynamic>>{
      for (final row in typeAttributeRows)
        if ((int.tryParse('${row['item_id']}') ?? 0) > 0)
          int.parse('${row['item_id']}'): row,
    };
    final optionSetRows = definitionRows.where(
      (row) => row['kind'] == 'option_set',
    );
    final orderedAttributeRows = [...attributeRows]
      ..sort((left, right) {
        final leftId = int.tryParse('${left['id']}') ?? 0;
        final rightId = int.tryParse('${right['id']}') ?? 0;
        final leftType = typeAttributesById[leftId];
        final rightType = typeAttributesById[rightId];
        final leftOrder = leftType == null
            ? 1 << 30
            : int.tryParse('${leftType['sort_order']}') ?? 0;
        final rightOrder = rightType == null
            ? 1 << 30
            : int.tryParse('${rightType['sort_order']}') ?? 0;
        final order = leftOrder.compareTo(rightOrder);
        return order != 0
            ? order
            : '${left['name'] ?? ''}'.compareTo('${right['name'] ?? ''}');
      });
    final valueRows =
        (valuesResult as ApiSuccess<List<Map<String, dynamic>>>).data;
    final savedAttributeIds = <int>{
      for (final row in valueRows)
        if ((row['kind'] == null || row['kind'] == 'attribute') &&
            (row['option_id'] != null ||
                row['display_value'] != null ||
                row['value'] != null) &&
            (int.tryParse('${row['item_id']}') ?? 0) > 0)
          int.parse('${row['item_id']}'),
    };
    final visibleAttributeRows = orderedAttributeRows
        .where((row) {
          final id = int.tryParse('${row['id']}') ?? 0;
          return typeAttributesById.containsKey(id) ||
              savedAttributeIds.contains(id);
        })
        .toList(growable: false);
    final availableAttributeRows = orderedAttributeRows
        .where((row) {
          final id = int.tryParse('${row['id']}') ?? 0;
          return id > 0 &&
              !typeAttributesById.containsKey(id) &&
              !savedAttributeIds.contains(id);
        })
        .toList(growable: false);
    var definitions = <AttributeDefinition>[];
    for (final row in visibleAttributeRows) {
      final id = int.tryParse('${row['id']}') ?? 0;
      if (id <= 0) continue;
      final typeDefinition = typeAttributesById[id];
      definitions.add(
        AttributeDefinition(
          id: id,
          name: '${row['name'] ?? ''}',
          code: '${row['code'] ?? ''}',
          dataType: '${row['data_type'] ?? 'text'}',
          isRequired: typeDefinition == null
              ? row['is_required'] == true
              : typeDefinition['is_required'] == true,
          optionSetId: int.tryParse('${row['option_set_id']}'),
          unitId: int.tryParse('${row['unit_id']}'),
          isTypeLinked: typeDefinition != null,
        ),
      );
    }
    final unitIds = [
      ...definitions,
      ...[
        for (final row in availableAttributeRows)
          AttributeDefinition(
            id: int.tryParse('${row['id']}') ?? 0,
            name: '${row['name'] ?? ''}',
            code: '${row['code'] ?? ''}',
            dataType: '${row['data_type'] ?? 'text'}',
            isRequired: false,
            optionSetId: int.tryParse('${row['option_set_id']}'),
            unitId: int.tryParse('${row['unit_id']}'),
            isTypeLinked: false,
          ),
      ],
    ].map((definition) => definition.unitId).whereType<int>().toSet();
    final unitLabels = <int, String>{};
    if (unitIds.isNotEmpty) {
      final unitsResult = await _rows(ProductAttributesEndpoints.units, {
        'select': 'id,name,symbol',
        'id': 'in.(${unitIds.join(',')})',
        'order': 'id.asc',
      });
      final unitsFailure =
          _failure<ProductAttributesData, List<Map<String, dynamic>>>(
            unitsResult,
          );
      if (unitsFailure != null) return unitsFailure;
      for (final row
          in (unitsResult as ApiSuccess<List<Map<String, dynamic>>>).data) {
        final id = int.tryParse('${row['id']}');
        if (id == null) continue;
        final symbol = row['symbol']?.toString().trim() ?? '';
        final name = row['name']?.toString().trim() ?? '';
        unitLabels[id] = symbol.isNotEmpty ? symbol : name;
      }
      definitions = [
        for (final definition in definitions)
          AttributeDefinition(
            id: definition.id,
            name: definition.name,
            code: definition.code,
            dataType: definition.dataType,
            isRequired: definition.isRequired,
            optionSetId: definition.optionSetId,
            unitId: definition.unitId,
            unitLabel: unitLabels[definition.unitId],
            isTypeLinked: definition.isTypeLinked,
          ),
      ];
    }

    final optionValueRows =
        (optionValuesResult as ApiSuccess<List<Map<String, dynamic>>>).data;
    final productOptionSetIds = <int>{
      for (final row in optionSetRows)
        if ((int.tryParse('${row['option_set_id'] ?? row['item_id']}') ?? 0) >
            0)
          int.parse('${row['option_set_id'] ?? row['item_id']}'),
      for (final row in optionValueRows)
        if ((int.tryParse('${row['option_set_id']}') ?? 0) > 0)
          int.parse('${row['option_set_id']}'),
    };
    final allOptionSetIds = <int>{
      ...productOptionSetIds,
      for (final definition in definitions)
        if (definition.optionSetId != null) definition.optionSetId!,
    };

    final optionSetMetadata = <int, Map<String, dynamic>>{};
    if (productOptionSetIds.isNotEmpty) {
      final result = await _rows(ProductAttributesEndpoints.optionSets, {
        'select': 'id,name,selection_type,is_active',
        'id': 'in.(${productOptionSetIds.join(',')})',
        'order': 'id.asc',
      });
      final failure =
          _failure<ProductAttributesData, List<Map<String, dynamic>>>(result);
      if (failure != null) return failure;
      for (final row
          in (result as ApiSuccess<List<Map<String, dynamic>>>).data) {
        final id = int.tryParse('${row['id']}');
        if (id != null) optionSetMetadata[id] = row;
      }
    }

    final orderedOptionSetIds = allOptionSetIds.toList()..sort();
    final allOptions = <int, List<AttributeOption>>{};
    final activeOptions = <int, List<AttributeOption>>{};
    if (allOptionSetIds.isNotEmpty) {
      final result = await _rows(ProductAttributesEndpoints.options, {
        'select': 'id,name,option_set_id,sort_order,is_active',
        'option_set_id': 'in.(${orderedOptionSetIds.join(',')})',
        'order': 'sort_order.asc,name.asc,id.asc',
      });
      final failure =
          _failure<ProductAttributesData, List<Map<String, dynamic>>>(result);
      if (failure != null) return failure;
      for (final row
          in (result as ApiSuccess<List<Map<String, dynamic>>>).data) {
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
          activeOptions.putIfAbsent(setId, () => []).add(option);
        }
      }
    }

    final optionSets = <ProductOptionSetDefinition>[];
    for (final row in optionSetRows) {
      final id = int.tryParse('${row['option_set_id'] ?? row['item_id']}');
      if (id == null || id <= 0) continue;
      final metadata = optionSetMetadata[id];
      optionSets.add(
        ProductOptionSetDefinition(
          id: id,
          name: '${metadata?['name'] ?? row['name'] ?? ''}',
          selectionType: '${metadata?['selection_type'] ?? 'single'}',
          isRequired: row['is_required'] == true,
          sortOrder: int.tryParse('${row['sort_order']}') ?? 0,
          options: List.unmodifiable(allOptions[id] ?? const []),
        ),
      );
    }
    optionSets.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    final availableAttributes = <AttributeDefinition>[
      for (final row in availableAttributeRows)
        AttributeDefinition(
          id: int.tryParse('${row['id']}') ?? 0,
          name: '${row['name'] ?? ''}',
          code: '${row['code'] ?? ''}',
          dataType: '${row['data_type'] ?? 'text'}',
          isRequired: false,
          optionSetId: int.tryParse('${row['option_set_id']}'),
          unitId: int.tryParse('${row['unit_id']}'),
          unitLabel: unitLabels[int.tryParse('${row['unit_id']}') ?? -1],
          isTypeLinked: false,
        ),
    ];
    final definitionsById = {
      for (final definition in definitions) definition.id: definition,
    };
    final attributeValues = <int, Object?>{};
    for (final row in valueRows) {
      final kind = row['kind'];
      if (kind != null && kind != 'attribute') continue;
      final id = int.tryParse('${row['item_id']}');
      if (id == null || !definitionsById.containsKey(id)) continue;
      final optionId = int.tryParse('${row['option_id']}');
      final rawValue = row['display_value'] ?? row['value'];
      if (optionId != null) {
        attributeValues[id] = optionId;
      } else if (rawValue != null) {
        attributeValues[id] = rawValue;
      }
    }

    final attributeOptions = <int, List<AttributeOption>>{};
    for (final definition in definitions) {
      final setId = definition.optionSetId;
      if (setId != null) {
        attributeOptions[setId] = List.unmodifiable(
          activeOptions[setId] ?? const [],
        );
      }
    }
    final optionValues = <ProductOptionValue>[];
    for (final row in optionValueRows) {
      final setId = int.tryParse('${row['option_set_id']}');
      final optionId = int.tryParse('${row['option_id']}');
      if (setId == null || optionId == null) continue;
      optionValues.add(
        ProductOptionValue(
          optionSetId: setId,
          optionId: optionId,
          sortOrder: int.tryParse('${row['sort_order']}') ?? 0,
        ),
      );
    }

    return ApiSuccess(
      ProductAttributesData(
        definitions: List.unmodifiable(definitions),
        attributeValues: Map.unmodifiable(attributeValues),
        attributeOptions: Map.unmodifiable(attributeOptions),
        optionSets: List.unmodifiable(optionSets),
        optionValues: List.unmodifiable(optionValues),
        availableAttributes: List.unmodifiable(availableAttributes),
      ),
    );
  }

  @override
  Future<ApiResult<int>> countValuesRemovedByTypeChange({
    required int productId,
    required int nextProductTypeId,
    required Set<int> currentAttributeIds,
    required Set<int> currentOptionSetIds,
  }) async {
    if (productId <= 0) return const ApiSuccess(0);
    final definitionsResult =
        await _rows(ProductAttributesEndpoints.typeDefinitions, {
          'select': 'item_id,kind,option_set_id',
          'product_type_id': 'eq.$nextProductTypeId',
          'is_active': 'eq.true',
        });
    final definitionsFailure = _failure<int, List<Map<String, dynamic>>>(
      definitionsResult,
    );
    if (definitionsFailure != null) return definitionsFailure;

    final optionValuesResult = await _rows(
      ProductAttributesEndpoints.productOptionValues,
      {'select': 'option_set_id,option_id', 'product_id': 'eq.$productId'},
    );
    final optionValuesFailure = _failure<int, List<Map<String, dynamic>>>(
      optionValuesResult,
    );
    if (optionValuesFailure != null) return optionValuesFailure;

    final nextDefinitions =
        (definitionsResult as ApiSuccess<List<Map<String, dynamic>>>).data;
    final persistedOptions =
        (optionValuesResult as ApiSuccess<List<Map<String, dynamic>>>).data;
    final allowedOptionSetIds = <int>{
      for (final row in nextDefinitions)
        if (row['kind'] == 'option_set' &&
            (int.tryParse('${row['option_set_id'] ?? row['item_id']}') ?? 0) >
                0)
          int.parse('${row['option_set_id'] ?? row['item_id']}'),
    };
    final persistedOptionSetIds = <int>{
      for (final row in persistedOptions)
        if (int.tryParse('${row['option_set_id']}') != null)
          int.parse('${row['option_set_id']}'),
    };
    final currentOnlyOptionSetIds = currentOptionSetIds.difference(
      persistedOptionSetIds,
    );
    final removedOptions =
        persistedOptions.where((row) {
          final setId = int.tryParse('${row['option_set_id']}');
          return setId == null || !allowedOptionSetIds.contains(setId);
        }).length +
        currentOnlyOptionSetIds
            .where((id) => !allowedOptionSetIds.contains(id))
            .length;
    // Attributes are product-level data and survive product-type changes.
    return ApiSuccess(removedOptions);
  }
}
