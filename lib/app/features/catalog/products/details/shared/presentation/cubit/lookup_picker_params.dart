import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class CatalogLookupPickerParams {
  const CatalogLookupPickerParams(
    this.kind, {
    this.selectedIds = const {},
    this.parentId,
    this.activeOnly = true,
  });

  final CatalogLookupKind kind;
  final Set<int> selectedIds;
  final int? parentId;
  final bool activeOnly;
}
