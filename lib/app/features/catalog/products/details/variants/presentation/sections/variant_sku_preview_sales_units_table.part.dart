part of 'variant_sku_preview.dart';

extension _VariantsContentSalesUnitsTable on _VariantsContentState {
  Widget _buildVariantTable(
    BuildContext context,
    VariantsSectionState state,
    List<VariantDraft> rows,
    bool canManage, {
    bool loading = false,
    Widget? error,
  }) {
    final tableController =
        widget.scope.salesUnitsTableController ?? _fallbackTable;
    final tableRows = [
      for (final row in rows)
        SalesUnitsTableRow<Object>(
          key:
              SalesUnitsRowKey.tryParse(row.key) ??
              DraftSalesUnitsRowKey(row.key),
          data: row,
          isActive: row.isActive,
          identityLabel: [
            row.colorName(state) ?? '',
            row.sizeName(state) ?? '',
            row.unitLabel(state) ?? '',
          ].where((value) => value.isNotEmpty).join(' · '),
          swatchHex: SalesUnitsVariantLabels.swatch(
            widget.scope,
            row.productColorId != null
                ? 'id:${row.productColorId}'
                : row.productColorTempId != null
                ? 'temp:${row.productColorTempId}'
                : null,
          ),
          colorName: row.colorName(state),
          sizeName: row.sizeName(state),
          unitName: row.unitLabel(state),
          sku: row.sku,
          variantName: row.variantName,
          isDefault: row.isDefault,
        ),
    ];
    final columnSet = VariantsBarcodeQuantityColumnSets.variants(
      canManage: canManage,
    );
    return SalesUnitsTable<SalesUnitsTableRow<Object>>(
      tab: SalesUnitsTab.variants,
      columnSet: columnSet,
      rows: tableRows,
      rowKeyFor: (row) => row.key,
      controller: tableController,
      loading: loading,
      errorState: error,

      selectionEnabled: canManage,
      onRowTap: (row) =>
          _openRowEditorTracked(context, row.key.value, canManage),
    );
  }
}
