import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/variant_row_labels.dart';

abstract final class SalesUnitsVariantFilters {
  static List<VariantDraft> applyRows(
    List<VariantDraft> rows,
    VariantsSectionState state,
    SalesUnitsQuery query, {
    Iterable<ProductDetailsBarcode> barcodes = const [],
  }) {
    final filtered = rows.where((row) {
      if (query.status == SalesUnitsStatusFilter.active && !row.isActive) {
        return false;
      }
      if (query.status == SalesUnitsStatusFilter.inactive && row.isActive) {
        return false;
      }
      if (query.variantRecord == SalesUnitsVariantRecordFilter.draft &&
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
          for (final barcode in barcodes)
            if (row.id != null &&
                barcode.variantId == row.id &&
                barcode.isActive)
              barcode.barcode,
        ];
        if (!values.any((value) => value.toLowerCase().contains(search))) {
          return false;
        }
      }
      return true;
    }).toList();

    final sizesById = {for (final size in state.sizes) size.id: size};
    filtered.sort((a, b) {
      for (final sort in query.sorts) {
        final comparison = switch (sort.key) {
          SalesUnitsSortKeys.draftsFirst =>
            (a.isPersisted ? 1 : 0).compareTo(b.isPersisted ? 1 : 0),
          SalesUnitsSortKeys.color =>
            (a.colorName(state) ?? '').toLowerCase().compareTo(
              (b.colorName(state) ?? '').toLowerCase(),
            ),
          SalesUnitsSortKeys.size => _compareSize(
            sizesById[a.sizeId],
            sizesById[b.sizeId],
          ),
          SalesUnitsSortKeys.sku =>
            a.sku.toLowerCase().compareTo(b.sku.toLowerCase()),
          SalesUnitsSortKeys.status =>
            (a.isActive ? 0 : 1).compareTo(b.isActive ? 0 : 1),
          _ => 0,
        };
        if (comparison != 0) {
          return sort.ascending ? comparison : -comparison;
        }
      }
      return 0;
    });
    return filtered;
  }

  static int _compareSize(VariantSizeOption? a, VariantSizeOption? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    final order = a.sortOrder.compareTo(b.sortOrder);
    return order != 0
        ? order
        : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  static bool hasActiveFilters(SalesUnitsQuery query) =>
      query.search.isNotEmpty ||
      query.colorKey != null ||
      query.sizeId != null ||
      query.status != SalesUnitsStatusFilter.all ||
      query.variantRecord != SalesUnitsVariantRecordFilter.all ||
      query.brokenReferenceOnly;
}
