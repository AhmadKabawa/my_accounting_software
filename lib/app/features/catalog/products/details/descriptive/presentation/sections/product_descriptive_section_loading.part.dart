part of 'product_descriptive_section.dart';

mixin _DescriptiveAssociationLoading on ProductDescriptiveSection {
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
}
