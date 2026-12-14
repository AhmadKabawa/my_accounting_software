import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/variant_row_labels.dart';

abstract final class SalesUnitsVariantFilters {
  static List<VariantDraft> applyRows(
    List<VariantDraft> rows,
    VariantsSectionState state,
    SalesUnitsQuery query,
  ) => rows.where((row) {
    if (query.status == SalesUnitsStatusFilter.active && !row.isActive) {
      return false;
    }
    if (query.status == SalesUnitsStatusFilter.inactive && row.isActive) {
      return false;
    }
    if (query.variantRecord == SalesUnitsVariantRecordFilter.drafts &&
        row.isPersisted) {
      return false;
    }
    if (query.variantRecord == SalesUnitsVariantRecordFilter.saved &&
        !row.isPersisted) {
      return false;
    }
    if (query.sizeId != null && row.sizeId != query.sizeId) return false;
    if (query.colorKey != null) {
      final selected = state.colors
          .where((color) => color.key == query.colorKey)
          .toList(growable: false);
      if (selected.isNotEmpty) {
        final color = selected.first;
        if (color.id != null && row.productColorId != color.id) return false;
        if (color.tempId != null &&
            row.productColorTempId != color.tempId) {
          return false;
        }
      } else {
        final colorId = int.tryParse(query.colorKey!.split(':').last);
        if (colorId != null && row.productColorId != colorId) return false;
        if (colorId == null &&
            (row.colorName(state) ?? '').toLowerCase() !=
                query.colorKey!.toLowerCase()) {
          return false;
        }
      }
    }
    if (query.brokenReferenceOnly) {
      final brokenColor =
          row.productColorId != null && row.colorName(state) == null;
      final brokenSize = row.sizeId != null && row.sizeName(state) == null;
      if (!brokenColor && !brokenSize) return false;
    }
    final search = query.search.trim().toLowerCase();
    if (search.isNotEmpty) {
      final values = [
        row.sku,
        row.variantName,
        row.colorName(state) ?? '',
        row.sizeName(state) ?? '',
        row.unitLabel(state) ?? '',
      ];
      if (!values.any((value) => value.toLowerCase().contains(search))) {
        return false;
      }
    }
    return true;
  }).toList(growable: false);

  static bool hasActiveFilters(SalesUnitsQuery query) =>
      query.search.isNotEmpty ||
      query.colorKey != null ||
      query.sizeId != null ||
      query.status != SalesUnitsStatusFilter.all ||
      query.variantRecord != SalesUnitsVariantRecordFilter.all ||
      query.brokenReferenceOnly;
}
