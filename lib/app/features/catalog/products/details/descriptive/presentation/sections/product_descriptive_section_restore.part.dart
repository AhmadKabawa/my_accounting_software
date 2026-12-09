part of 'product_descriptive_section.dart';

mixin _DescriptiveAssociationRestore on _ProductDescriptiveSectionBase {
  @override
  void discard() {
    _submitted = null;
    final snapshot = jsonDecode(jsonEncode(_baseline)) as Map<String, Object?>;
    _selected = {
      CatalogLookupKind.ageGroups: List<int>.from(snapshot['age_groups'] as List),
      CatalogLookupKind.seasons: List<int>.from(snapshot['seasons'] as List),
      CatalogLookupKind.collections: List<int>.from(snapshot['collections'] as List),
      CatalogLookupKind.sports: List<int>.from(snapshot['sports'] as List),
      CatalogLookupKind.tags: List<int>.from(snapshot['tags'] as List),
      CatalogLookupKind.materials: [
        for (final row in snapshot['materials'] as List)
          _int(row['material_id'])!,
      ],
      CatalogLookupKind.fabricTypes: [
        for (final row in snapshot['fabrics'] as List)
          _int(row['fabric_type_id'])!,
      ],
      CatalogLookupKind.careInstructions: [
        for (final row in snapshot['care_instructions'] as List)
          _int(row['care_instruction_id'])!,
      ],
    };
    materialPercentages = {
      for (final row in snapshot['materials'] as List)
        _int(row['material_id'])!:
            _string(row['percentage']),
    };
    primaryMaterials = {
      for (final row in snapshot['materials'] as List)
        if (row['is_primary'] == true) _int(row['material_id'])!,
    };
    primaryFabrics = {
      for (final row in snapshot['fabrics'] as List)
        if (row['is_primary'] == true) _int(row['fabric_type_id'])!,
    };
    fabricNotes = {
      for (final row in snapshot['fabrics'] as List)
        _int(row['fabric_type_id'])!:
            row['notes'],
    };
    careInstructionNotes = {
      for (final row in snapshot['care_instructions'] as List)
        _int(row['care_instruction_id'])!:
            row['notes'],
    };
    careInstructionSortOrders = {
      for (final row in snapshot['care_instructions'] as List)
        _int(row['care_instruction_id'])!:
            _int(row['sort_order']) ?? 0,
    };
    notifyListeners();
  }
}
