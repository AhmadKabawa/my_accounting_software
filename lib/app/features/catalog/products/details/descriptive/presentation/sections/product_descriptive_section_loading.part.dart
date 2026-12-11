part of 'product_descriptive_section.dart';

mixin _DescriptiveAssociationLoading on _ProductDescriptiveSectionBase {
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

    final result = await repository.load(productId);
    result.fold(
      (loadFailure) => failure = loadFailure,
      (data) {
        _selected = {
          CatalogLookupKind.ageGroups: data.ageGroups,
          CatalogLookupKind.seasons: data.seasons,
          CatalogLookupKind.collections: data.collections,
          CatalogLookupKind.sports: data.sports,
          CatalogLookupKind.tags: data.tags,
          CatalogLookupKind.materials: _ids(data.materials, 'material_id'),
          CatalogLookupKind.fabricTypes: _ids(data.fabrics, 'fabric_type_id'),
          CatalogLookupKind.careInstructions:
              _ids(data.careInstructions, 'care_instruction_id'),
        };
        materialPercentages = {
          for (final row in data.materials)
            if (_int(row['material_id']) != null)
              _int(row['material_id'])!: _string(row['percentage']),
        };
        primaryMaterials = {
          for (final row in data.materials)
            if (row['is_primary'] == true && _int(row['material_id']) != null)
              _int(row['material_id'])!,
        };
        primaryFabrics = {
          for (final row in data.fabrics)
            if (row['is_primary'] == true && _int(row['fabric_type_id']) != null)
              _int(row['fabric_type_id'])!,
        };
        fabricNotes = {
          for (final row in data.fabrics)
            if (_int(row['fabric_type_id']) != null)
              _int(row['fabric_type_id'])!: row['notes']?.toString(),
        };
        careInstructionNotes = {
          for (final row in data.careInstructions)
            if (_int(row['care_instruction_id']) != null)
              _int(row['care_instruction_id'])!: row['notes']?.toString(),
        };
        careInstructionSortOrders = {
          for (final row in data.careInstructions)
            if (_int(row['care_instruction_id']) != null)
              _int(row['care_instruction_id'])!:
                  _int(row['sort_order']) ?? 0,
        };
      },
    );

    if (failure != null) {
      loading = false;
      _loadFuture = null;
      notifyListeners();
      return;
    }

    _baseline = _snapshot();
    final selectedMaterials =
        _selected[CatalogLookupKind.materials] ?? const <int>[];
    if (selectedMaterials.length == 1) {
      final onlyMaterialId = selectedMaterials.single;
      materialPercentages[onlyMaterialId] = '100';
      primaryMaterials = {onlyMaterialId};
    }
    loading = false;
    notifyListeners();
  }

  List<int> _ids(List<Map<String, Object?>> rows, String key) => [
    for (final row in rows)
      if (_int(row[key]) != null) _int(row[key])!,
  ];

  @override
  int? _int(Object? value) => int.tryParse(value.toString());

  @override
  String _string(Object? value) => value == null ? '' : value.toString();
}
