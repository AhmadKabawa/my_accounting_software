part of 'product_descriptive_section.dart';

const int _basisPointsPerPercent = 10000;
const int _maxMaterialPercentage = 100;
const int _fullMaterialPercentageBasisPoints =
    _basisPointsPerPercent * _maxMaterialPercentage;

mixin _DescriptiveAssociationDraft on _ProductDescriptiveSectionBase {
  List<int> idsFor(CatalogLookupKind kind) =>
      List<int>.unmodifiable(_selected[kind] ?? const []);

  void updateLookup(CatalogLookupKind kind, List<int> ids) {
    final unique = <int>[];
    for (final id in ids) {
      if (id > 0 && !unique.contains(id)) unique.add(id);
    }
    _selected = {..._selected, kind: unique};

    if (kind == CatalogLookupKind.careInstructions) {
      for (var index = 0; index < unique.length; index++) {
        careInstructionSortOrders.putIfAbsent(unique[index], () => index);
      }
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
      } else if (basisPoints <= 0 || basisPoints > _fullMaterialPercentageBasisPoints) {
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
    if (allValid && totalBasisPoints != _fullMaterialPercentageBasisPoints) {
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

  int? _percentageBasisPoints(String raw) {
    final value = raw.trim().replaceAll(',', '.');
    final match = RegExp(r'^(\d+)(?:\.(\d{1,4}))?$').firstMatch(value);
    if (match == null) return null;
    final whole = int.tryParse(match.group(1)!);
    if (whole == null) return null;
    final fraction = (match.group(2) ?? '').padRight(4, '0');
    final fractional = fraction.isEmpty ? 0 : int.tryParse(fraction);
    if (fractional == null) return null;
    return whole * _basisPointsPerPercent + fractional;
  }

  @override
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
          'notes': fabricNotes[id],
        },
    ],
    'care_instructions': [
      for (final id in idsFor(CatalogLookupKind.careInstructions))
        {
          'care_instruction_id': id,
          'sort_order': careInstructionSortOrders[id] ??
              idsFor(CatalogLookupKind.careInstructions).indexOf(id),
          'notes': careInstructionNotes[id],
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

    final materialIds = {
      for (final row in _baseline['materials'] as List<Map<String, Object?>>)
        row['material_id'] as int,
    };
    final fabricIds = {
      for (final row in _baseline['fabrics'] as List<Map<String, Object?>>)
        row['fabric_type_id'] as int,
    };
    final careIds = {
      for (final row in
          _baseline['care_instructions'] as List<Map<String, Object?>>)
        row['care_instruction_id'] as int,
    };
    materialPercentages = {
      for (final id in materialIds)
        if (materialPercentages.containsKey(id)) id: materialPercentages[id]!,
    };
    primaryMaterials = primaryMaterials.intersection(materialIds);
    primaryFabrics = primaryFabrics.intersection(fabricIds);
    fabricNotes = {
      for (final id in fabricIds)
        if (fabricNotes.containsKey(id)) id: fabricNotes[id],
    };
    careInstructionNotes = {
      for (final id in careIds)
        if (careInstructionNotes.containsKey(id)) id: careInstructionNotes[id],
    };
    careInstructionSortOrders = {
      for (final id in careIds)
        if (careInstructionSortOrders.containsKey(id))
          id: careInstructionSortOrders[id]!,
    };
    notifyListeners();
  }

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
