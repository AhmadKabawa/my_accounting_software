part of 'variant_sku_preview.dart';

extension _VariantsContentSalesUnitsTable on _VariantsContentState {
  Widget _buildVariantTable(
    BuildContext context,
    VariantsSectionState state,
    List<VariantDraft> rows,
    bool canManage,
  ) {
    final selectionController = widget.scope.salesUnitsViewController;
    final selectedKeys =
        selectionController?.state.selectedRowKeys ?? const <String>{};
    final visibleKeys = rows.map((row) => row.key).toSet();
    final selectedVisible = selectedKeys.intersection(visibleKeys);
    final selectedPersisted = rows
        .where((row) => selectedKeys.contains(row.key) && row.id != null)
        .toList(growable: false);
    final activeIds = selectedPersisted
        .where((row) => row.isActive)
        .map((row) => row.id!)
        .toSet();
    final inactiveIds = selectedPersisted
        .where((row) => !row.isActive)
        .map((row) => row.id!)
        .toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selectionController?.state.selectionMode == true &&
            selectedKeys.isNotEmpty)
          BulkActionBar(
            selectedCount: selectedKeys.length,
            hiddenSelectedCount: selectedKeys.difference(visibleKeys).length,
            pageSelectionState: selectedVisible.isEmpty
                ? PageSelectionState.none
                : selectedVisible.length == visibleKeys.length
                ? PageSelectionState.all
                : PageSelectionState.partial,
            onSelectPage: (select) => selectionController!.setSelectedRowKeys(
              select
                  ? {...selectedKeys, ...visibleKeys}
                  : selectedKeys.difference(visibleKeys),
            ),
            onClear: selectionController!.clearSelection,
            actions: [
              if (activeIds.isNotEmpty)
                BulkAction(
                  labelKey: ProductVariantsKeys.removeVariant,
                  icon: AppIcons.block,
                  permission: const Permission('catalog.manage'),
                  destructive: true,
                  confirm: (context, count) => showConfirmDialog(
                    context,
                    titleKey: ProductVariantsKeys.bulkDeactivateTitle,
                    messageKey: ProductVariantsKeys.bulkDeactivateMessage,
                    messageArgs: {'count': activeIds.length.toString()},
                    severity: ConfirmDialogSeverity.warning,
                    confirmLabelKey: ProductVariantsKeys.removeVariant,
                  ),
                  onRun: () async {
                    widget.cubit.setActiveVariants(activeIds, false);
                    selectionController.clearSelection();
                  },
                ),
              if (inactiveIds.isNotEmpty)
                BulkAction(
                  labelKey: ProductVariantsKeys.activateVariant,
                  icon: AppIcons.check,
                  permission: const Permission('catalog.manage'),
                  onRun: () async {
                    widget.cubit.setActiveVariants(inactiveIds, true);
                    selectionController.clearSelection();
                  },
                ),
            ],
          ),
        AppDataView<VariantDraft>(
              mode: AppViewMode.table,
              rows: rows,
              rowId: (row) => row.key,
              selectedIds: selectedKeys.cast<Object>().toSet(),
              onSelectionChanged:
                  selectionController?.state.selectionMode == true
                      ? (ids) =>
                          selectionController!.setSelectedRowKeys(ids.cast<String>())
                      : null,
              columns: [
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.variantName,
                  priority: DataTableColumnPriority.primary,
                  cellBuilder: (context, row) => row.variantName.trim().isEmpty
                      ? AppText(
                          ProductVariantsKeys.notSelected,
                          type: AppTextType.bodyMedium,
                        )
                      : AppText.raw(
                          row.variantName,
                          type: AppTextType.bodyMedium,
                        ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.manualSku,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) => Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppText.raw(
                      row.sku,
                      type: AppTextType.bodyMedium,
                    ),
                  ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.chooseColor,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) =>
                      row.colorName(state) == null
                          ? AppText(
                              ProductVariantsKeys.notSelected,
                              type: AppTextType.bodySmall,
                            )
                          : AppText.raw(
                              row.colorName(state)!,
                              type: AppTextType.bodySmall,
                            ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.chooseSize,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) =>
                      row.sizeName(state) == null
                          ? AppText(
                              ProductVariantsKeys.notSelected,
                              type: AppTextType.bodySmall,
                            )
                          : AppText.raw(
                              row.sizeName(state)!,
                              type: AppTextType.bodySmall,
                            ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.chooseUnit,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) =>
                      row.unitLabel(state) == null
                          ? AppText(
                              ProductVariantsKeys.notSelected,
                              type: AppTextType.bodySmall,
                            )
                          : AppText.raw(
                              row.unitLabel(state)!,
                              type: AppTextType.bodySmall,
                            ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.skuStatus,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) => AppText(
                    variantSkuStatusLabel(row),
                    type: AppTextType.bodySmall,
                  ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.defaultVariant,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) => AppText(
                    row.isDefault
                        ? ProductVariantsKeys.defaultVariant
                        : ProductVariantsKeys.notSelected,
                    type: AppTextType.bodySmall,
                  ),
                ),
                DataTableColumn<VariantDraft>(
                  labelKey: ProductVariantsKeys.activeVariant,
                  priority: DataTableColumnPriority.secondary,
                  cellBuilder: (context, row) => AppText(
                    row.isActive
                        ? ProductVariantsKeys.activeVariant
                        : ProductVariantsKeys.inactiveVariant,
                    type: AppTextType.bodySmall,
                  ),
                ),
              ],
              cardBuilder: (context, row) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (row.variantName.isEmpty)
                    AppText(
                      ProductVariantsKeys.notSelected,
                      type: AppTextType.titleSmall,
                    )
                  else
                    AppText.raw(
                      row.variantName,
                      type: AppTextType.titleSmall,
                    ),
                  SizedBox(height: context.ui.spacing.xs),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppText.raw(row.sku, type: AppTextType.bodyMedium),
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  AppText.raw(
                    '${row.colorName(state) ?? ''} · ${row.sizeName(state) ?? ''} · ${row.unitLabel(state) ?? ''}',
                    type: AppTextType.bodySmall,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  AppText(
                    row.isActive
                        ? ProductVariantsKeys.activeVariant
                        : ProductVariantsKeys.inactiveVariant,
                    type: AppTextType.bodySmall,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  AppText(
                    row.isDefault
                        ? ProductVariantsKeys.defaultVariant
                        : ProductVariantsKeys.notSelected,
                    type: AppTextType.bodySmall,
                  ),
                ],
              ),
              onRowActivated: (row) => unawaited(
                _openRowEditor(context, row.key, canManage),
              ),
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
