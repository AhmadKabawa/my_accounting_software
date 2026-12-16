part of 'variant_sku_preview.dart';


extension _VariantsContentSalesUnitsTable on _VariantsContentState {
  Widget _buildVariantTable(
    BuildContext context,
    VariantsSectionState state,
    List<VariantDraft> rows,
    bool canManage,
  ) {
    final controller = widget.scope.salesUnitsViewController;
    final selectionEnabled =
        canManage && (controller?.state.selectionMode ?? false);
    final selectedKeys = controller?.state.selectedRowKeys ?? const <String>{};
    void showBulkResult(SalesUnitsBulkOperationResult result) {
      final reasons = result.skippedByReason.entries
          .map((entry) => '${entry.value} ${entry.key.tr(context: context)}')
          .join('، ');
      MessageViewWidgets.showMessage(
        context,
        messageKey: SalesUnitsKeys.bulkOperationSummary,
        messageArgs: {
          'executed': result.executedCount.toString(),
          'skipped': result.skippedCount.toString(),
          'reasons': reasons.isEmpty
              ? SalesUnitsKeys.noSkipReasons.tr(context: context)
              : reasons,
        },
        type: result.skippedCount > 0 ? MessageType.warning : MessageType.success,
      );
    }
    final selectedVisibleRows = rows
        .where((row) => selectedKeys.contains(row.key))
        .toList(growable: false);
    final selectedColorKeys = selectedVisibleRows
        .map((row) {
          for (final color in state.colors) {
            if ((row.productColorId != null && color.id == row.productColorId) ||
                (row.productColorTempId != null &&
                    color.tempId == row.productColorTempId)) {
              return color.key;
            }
          }
          return null;
        })
        .toSet();
    selectedColorKeys.remove(null);
    final tableController = widget.scope.salesUnitsTableController;
    final tableRows = [
      for (final row in rows)
        SalesUnitsTableRow<Object>(
          key: SalesUnitsRowKey.tryParse(row.key) ??
              DraftSalesUnitsRowKey(row.key),
          data: row,
          isActive: row.isActive,
          identityLabel: [
            row.colorName(state) ?? '',
            row.sizeName(state) ?? '',
            row.unitLabel(state) ?? '',
          ].where((value) => value.isNotEmpty).join(' · '),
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
      colorNameEditor: (context, row) => ProductColorRenameCell(
        row: row,
        state: state,
        cubit: widget.cubit,
        enabled: canManage,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selectionEnabled) ...[
          BulkActionBar(
            selectedCount: selectedKeys.length,
            hiddenSelectedCount: selectedKeys.difference(
              rows.map((row) => row.key).toSet(),
            ).length,
            onClear: () => controller?.clearSelection(),
            actions: [
              ..._buildVariantBulkActionsPrimary(
                context: context,
                state: state,
                selectedKeys: selectedKeys,
                selectedColorKeys: selectedColorKeys,
                showBulkResult: showBulkResult,
              ),
              ..._buildVariantBulkActionsSecondary(
                context: context,
                state: state,
                selectedKeys: selectedKeys,
                selectedColorKeys: selectedColorKeys,
                showBulkResult: showBulkResult,
              ),
            ],
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
        if (tableController != null)
          SalesUnitsTable<SalesUnitsTableRow<Object>>(
              tab: SalesUnitsTab.variants,
            columnSet: columnSet,
            rows: tableRows,
            rowKeyFor: (row) => row.key,
            controller: tableController,
            viewMode: AppViewMode.table,
            selectionEnabled: selectionEnabled,
            onRowTap: (row) => _openRowEditorTracked(
              context,
              row.key.value,
              canManage,
            ),
          )
        else
          AppDataView<VariantDraft>(
            mode: AppViewMode.table,
            rows: rows,
            rowId: (row) => row.key,
            selectedIds: selectedKeys,
            onSelectionChanged: selectionEnabled
                ? (ids) => controller?.setSelectedRowKeys(ids.cast<String>())
                : null,
            columns: [
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.variantName,
                priority: DataTableColumnPriority.primary,
                cellBuilder: (context, row) => row.variantName.trim().isEmpty
                    ? AppText(ProductVariantsKeys.notSelected)
                    : AppText.raw(row.variantName),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.manualSku,
                cellBuilder: (context, row) => Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppText.raw(row.sku),
                ),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: SalesUnitsKeys.colorColumn,
                cellBuilder: (context, row) => AppText.raw(row.colorName(state) ?? ''),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: SalesUnitsKeys.sizeColumn,
                cellBuilder: (context, row) => AppText.raw(row.sizeName(state) ?? ''),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: SalesUnitsKeys.unitColumn,
                cellBuilder: (context, row) => AppText.raw(row.unitLabel(state) ?? ''),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.skuStatus,
                cellBuilder: (context, row) => AppText(variantSkuStatusLabel(row)),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.defaultVariant,
                cellBuilder: (context, row) => row.isDefault
                    ? const AppText(SalesUnitsKeys.defaultColumn)
                    : const AppText(SalesUnitsKeys.emptyCell),
              ),
              DataTableColumn<VariantDraft>(
                labelKey: ProductVariantsKeys.activeVariant,
                cellBuilder: (context, row) => AppText(
                  row.isActive ? ProductVariantsKeys.activeVariant : ProductVariantsKeys.inactiveVariant,
                ),
              ),
            ],
            onRowActivated: (row) =>
                _openRowEditorTracked(context, row.key, canManage),
            emptyState: const AppEmptyState(
              icon: AppIcons.products,
              titleKey: ProductVariantsKeys.noVariants,
              descriptionKey: ProductVariantsKeys.variantsDescription,
              compact: true,
            ),
          ),
      ],
    );
  }
}
