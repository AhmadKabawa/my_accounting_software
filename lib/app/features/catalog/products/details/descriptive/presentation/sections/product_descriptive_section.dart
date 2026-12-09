import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/descriptive_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/localization/descriptive_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class ProductDescriptiveSection extends ChangeNotifier
    implements ProductSection {
  ProductDescriptiveSection({required this.productId, required this.api});

  final int productId;
  final IApiClient api;

  bool loading = true;
  Failure? failure;
  Map<CatalogLookupKind, List<int>> _selected = {};
  Map<int, String> materialPercentages = {};
  Set<int> primaryMaterials = {};
  Set<int> primaryFabrics = {};
  Map<String, Object?> _baseline = {
    'age_groups': <int>[],
    'seasons': <int>[],
    'collections': <int>[],
    'sports': <int>[],
    'tags': <int>[],
    'materials': <Map<String, Object?>>[],
    'fabrics': <Map<String, Object?>>[],
    'care_instructions': <Map<String, Object?>>[],
  };
  Map<String, Object?>? _submitted;
  Future<void>? _loadFuture;

  @override
  ProductSectionKey get sectionKey => ProductSectionKey.descriptive;

  @override
  bool get isDirty => jsonEncode(_snapshot()) != jsonEncode(_baseline);

  @override
  int get dirtyChanges {
    final current = _snapshot();
    final keys = {...current.keys, ..._baseline.keys};
    return keys.where(
      (key) => jsonEncode(current[key]) != jsonEncode(_baseline[key]),
    ).length;
  }

  Future<void> load() {
    if (_loadFuture != null) return _loadFuture!;
    _loadFuture = _load();
    return _loadFuture!;
  }

  Future<void> _load() async {
    if (productId <= 0) {
      _baseline = _snapshot();
      loading = false;
      notifyListeners();
      return;
    }

    loading = true;
    failure = null;
    notifyListeners();

    final responses = await Future.wait([
      _rows(DescriptiveEndpoints.ageGroups, 'age_group_id'),
      _rows(DescriptiveEndpoints.seasons, 'season_id'),
      _rows(DescriptiveEndpoints.collections, 'collection_id'),
      _rows(DescriptiveEndpoints.sports, 'sport_id'),
      _rows(DescriptiveEndpoints.tags, 'tag_id'),
      _rows(DescriptiveEndpoints.materials, 'material_id,percentage,is_primary'),
      _rows(DescriptiveEndpoints.fabrics, 'fabric_type_id,is_primary,notes'),
      _rows(
        DescriptiveEndpoints.careInstructions,
        'care_instruction_id,sort_order,notes',
      ),
    ]);

    Failure? loadFailure;
    final loadedRows = <List<Map<String, dynamic>>>[];
    for (final response in responses) {
      response.when(
        success: loadedRows.add,
        failure: (exception) {
          loadFailure ??= ExceptionMapper.map(exception);
          loadedRows.add(const []);
        },
      );
    }

    if (loadFailure != null) {
      failure = loadFailure;
      loading = false;
      _loadFuture = null;
      notifyListeners();
      return;
    }

    _selected = {
      CatalogLookupKind.ageGroups: _ids(loadedRows[0], 'age_group_id'),
      CatalogLookupKind.seasons: _ids(loadedRows[1], 'season_id'),
      CatalogLookupKind.collections: _ids(loadedRows[2], 'collection_id'),
      CatalogLookupKind.sports: _ids(loadedRows[3], 'sport_id'),
      CatalogLookupKind.tags: _ids(loadedRows[4], 'tag_id'),
      CatalogLookupKind.materials: _ids(loadedRows[5], 'material_id'),
      CatalogLookupKind.fabricTypes: _ids(loadedRows[6], 'fabric_type_id'),
      CatalogLookupKind.careInstructions: _ids(
        loadedRows[7],
        'care_instruction_id',
      ),
    };
    materialPercentages = {
      for (final row in loadedRows[5])
        if (_int(row['material_id']) != null)
          _int(row['material_id'])!: _string(row['percentage']),
    };
    primaryMaterials = {
      for (final row in loadedRows[5])
        if (row['is_primary'] == true && _int(row['material_id']) != null)
          _int(row['material_id'])!,
    };
    primaryFabrics = {
      for (final row in loadedRows[6])
        if (row['is_primary'] == true && _int(row['fabric_type_id']) != null)
          _int(row['fabric_type_id'])!,
    };

    _baseline = _snapshot();
    loading = false;
    notifyListeners();
  }

  Future<ApiResult<List<Map<String, dynamic>>>> _rows(
    AppEndpoint endpoint,
    String projection,
  ) => api.get<List<Map<String, dynamic>>>(
    endpoint,
    queryParameters: {
      'select': projection,
      'product_id': 'eq.' + productId.toString(),
    },
    fromJsonList: (rows) => rows
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false),
    requiresAuth: true,
  );

  static List<int> _ids(List<Map<String, dynamic>> rows, String key) => [
    for (final row in rows)
      if (_int(row[key]) != null) _int(row[key])!,
  ];

  static int? _int(Object? value) => int.tryParse(value.toString());

  static String _string(Object? value) => value == null ? '' : value.toString();

  List<int> idsFor(CatalogLookupKind kind) =>
      List<int>.unmodifiable(_selected[kind] ?? const []);

  void updateLookup(CatalogLookupKind kind, List<int> ids) {
    final unique = <int>[];
    for (final id in ids) {
      if (id > 0 && !unique.contains(id)) unique.add(id);
    }
    _selected = {..._selected, kind: unique};

    if (kind == CatalogLookupKind.materials) {
      materialPercentages = {
        for (final id in unique) id: materialPercentages[id] ?? '',
      };
      primaryMaterials = primaryMaterials.intersection(unique.toSet());
    } else if (kind == CatalogLookupKind.fabricTypes) {
      primaryFabrics = primaryFabrics.intersection(unique.toSet());
    }
    notifyListeners();
  }

  void updateMaterialPercentage(int materialId, String value) {
    materialPercentages = {...materialPercentages, materialId: value.trim()};
    notifyListeners();
  }

  void setPrimaryMaterial(int materialId, bool value) {
    primaryMaterials = value ? {materialId} : <int>{};
    notifyListeners();
  }

  void setPrimaryFabric(int fabricTypeId, bool value) {
    primaryFabrics = value ? {fabricTypeId} : <int>{};
    notifyListeners();
  }

  @override
  List<SectionIssue> validate() {
    final materials = idsFor(CatalogLookupKind.materials);
    if (materials.isEmpty) return const [];

    final issues = <SectionIssue>[];
    var totalBasisPoints = 0;
    var allValid = true;
    for (final id in materials) {
      final raw = materialPercentages[id] ?? '';
      final basisPoints = _percentageBasisPoints(raw);
      if (basisPoints == null) {
        allValid = false;
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.descriptive,
            fieldKey: 'material_' + id.toString(),
            messageKey: raw.trim().isEmpty
                ? ProductDescriptiveKeys.materialPercentageRequired
                : ProductDescriptiveKeys.materialPercentageInvalid,
          ),
        );
      } else if (basisPoints <= 0 || basisPoints > 1000000) {
        allValid = false;
        issues.add(
          SectionIssue(
            sectionKey: ProductSectionKey.descriptive,
            fieldKey: 'material_' + id.toString(),
            messageKey: ProductDescriptiveKeys.materialPercentageInvalid,
          ),
        );
      } else {
        totalBasisPoints += basisPoints;
      }
    }
    if (allValid && totalBasisPoints != 1000000) {
      issues.add(
        const SectionIssue(
          sectionKey: ProductSectionKey.descriptive,
          fieldKey: 'materials_total',
          messageKey: ProductDescriptiveKeys.materialPercentageTotal,
        ),
      );
    }
    return issues;
  }

  static int? _percentageBasisPoints(String raw) {
    final value = raw.trim().replaceAll(',', '.');
    final match = RegExp(r'^(\d+)(?:\.(\d{1,4}))?$').firstMatch(value);
    if (match == null) return null;
    final whole = int.tryParse(match.group(1)!);
    if (whole == null) return null;
    final fraction = (match.group(2) ?? '').padRight(4, '0');
    final fractional = fraction.isEmpty ? 0 : int.tryParse(fraction);
    if (fractional == null) return null;
    return whole * 10000 + fractional;
  }

  Map<String, Object?> _snapshot() => {
    'age_groups': idsFor(CatalogLookupKind.ageGroups),
    'seasons': idsFor(CatalogLookupKind.seasons),
    'collections': idsFor(CatalogLookupKind.collections),
    'sports': idsFor(CatalogLookupKind.sports),
    'tags': idsFor(CatalogLookupKind.tags),
    'materials': [
      for (final id in idsFor(CatalogLookupKind.materials))
        {
          'material_id': id,
          'percentage': materialPercentages[id] ?? '',
          'is_primary': primaryMaterials.contains(id),
        },
    ],
    'fabrics': [
      for (final id in idsFor(CatalogLookupKind.fabricTypes))
        {
          'fabric_type_id': id,
          'is_primary': primaryFabrics.contains(id),
          'notes': null,
        },
    ],
    'care_instructions': [
      for (final id in idsFor(CatalogLookupKind.careInstructions))
        {
          'care_instruction_id': id,
          'sort_order': idsFor(CatalogLookupKind.careInstructions).indexOf(id),
          'notes': null,
        },
    ],
  };

  Map<String, Object?> _rpcPayload(Map<String, Object?> snapshot) {
    final materials = snapshot['materials'] as List<Map<String, Object?>>;
    return {
      'age_groups': snapshot['age_groups'],
      'seasons': snapshot['seasons'],
      'collections': snapshot['collections'],
      'sports': snapshot['sports'],
      'tags': snapshot['tags'],
      'materials': [
        for (final row in materials)
          {
            'material_id': row['material_id'],
            'percentage': num.tryParse(
              row['percentage'].toString().replaceAll(',', '.'),
            ) ?? 0,
            'is_primary': row['is_primary'],
          },
      ],
      'fabrics': snapshot['fabrics'],
      'care_instructions': snapshot['care_instructions'],
    };
  }

  @override
  Map<String, Object?> buildPayload() {
    _submitted = _snapshot();
    return {'descriptive': _rpcPayload(_submitted!)};
  }

  @override
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  }) {
    _baseline = _submitted ?? _snapshot();
    _submitted = null;
    notifyListeners();
  }

  @override
  void discard() {
    _submitted = null;
    final snapshot = jsonDecode(jsonEncode(_baseline)) as Map<String, dynamic>;
    _selected = {
      CatalogLookupKind.ageGroups: List<int>.from(snapshot['age_groups'] as List),
      CatalogLookupKind.seasons: List<int>.from(snapshot['seasons'] as List),
      CatalogLookupKind.collections: List<int>.from(snapshot['collections'] as List),
      CatalogLookupKind.sports: List<int>.from(snapshot['sports'] as List),
      CatalogLookupKind.tags: List<int>.from(snapshot['tags'] as List),
      CatalogLookupKind.materials: [
        for (final row in snapshot['materials'] as List)
          _int((row as Map)['material_id'])!,
      ],
      CatalogLookupKind.fabricTypes: [
        for (final row in snapshot['fabrics'] as List)
          _int((row as Map)['fabric_type_id'])!,
      ],
      CatalogLookupKind.careInstructions: [
        for (final row in snapshot['care_instructions'] as List)
          _int((row as Map)['care_instruction_id'])!,
      ],
    };
    materialPercentages = {
      for (final row in snapshot['materials'] as List)
        _int((row as Map)['material_id'])!:
            _string((row as Map)['percentage']),
    };
    primaryMaterials = {
      for (final row in snapshot['materials'] as List)
        if ((row as Map)['is_primary'] == true) _int(row['material_id'])!,
    };
    primaryFabrics = {
      for (final row in snapshot['fabrics'] as List)
        if ((row as Map)['is_primary'] == true) _int(row['fabric_type_id'])!,
    };
    notifyListeners();
  }
}
