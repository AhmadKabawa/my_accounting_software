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

part 'product_descriptive_section_loading.part.dart';
part 'product_descriptive_section_draft.part.dart';
part 'product_descriptive_section_restore.part.dart';

abstract class _ProductDescriptiveSectionBase extends ChangeNotifier {
  _ProductDescriptiveSectionBase({
    required this.productId,
    required this.api,
  });

  final int productId;
  final IApiClient api;

  bool loading = true;
  Failure? failure;
  Map<CatalogLookupKind, List<int>> _selected = {};
  Map<int, String> materialPercentages = {};
  Set<int> primaryMaterials = {};
  Set<int> primaryFabrics = {};
  Map<int, String?> fabricNotes = {};
  Map<int, String?> careInstructionNotes = {};
  Map<int, int> careInstructionSortOrders = {};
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

  Map<String, Object?> _snapshot();
  int? _int(Object? value);
  String _string(Object? value);
  List<SectionIssue> validate();
  Map<String, Object?> buildPayload();
  void onSaved(
    ProductDefinitionSaveResult result, {
    required Map<String, Object?> submittedPayload,
  });
  void discard();
}

class ProductDescriptiveSection extends _ProductDescriptiveSectionBase
    with _DescriptiveAssociationLoading,
        _DescriptiveAssociationDraft,
        _DescriptiveAssociationRestore
    implements ProductSection {
  ProductDescriptiveSection({required super.productId, required super.api});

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
}
