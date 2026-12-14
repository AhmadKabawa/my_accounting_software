part of 'variant_sku_preview.dart';

extension _VariantsContentSalesUnitsTable on _VariantsContentState {
  Widget _buildVariantTable(
    BuildContext context,
    VariantsSectionState state,
    List<VariantDraft> rows,
    bool canManage,
  ) {
    final controller = widget.scope.salesUnitsViewController;
    final selectionEnabled = controller?.state.selectionMode ?? false;
    final selectedKeys = controller?.state.selectedRowKeys ?? const <String>{};
    final selectedIds = selectedKeys
        .where((key) => key.startsWith('id:'))
        .map((key) => int.tryParse(key.substring(3)))
        .whereType<int>()
        .toSet();
    final visibleIds = rows
        .where((row) => row.id != null)
        .map((row) => row.id!)
        .toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selectionEnabled && selectedIds.isNotEmpty) ...[
          BulkActionBar(
            selectedCount: selectedIds.length,
            hiddenSelectedCount: selectedKeys.difference(
              rows.map((row) => row.key).toSet(),
            ).length,
            onClear: () => controller?.setSelectedRowKeys(const {}),
            actions: [
              BulkAction(
                labelKey: SalesUnitsKeys.bulkActivate,
                icon: AppIcons.restore,
                permission: const Permission('catalog.manage'),
                onRun: () async {
                  widget.cubit.setActiveVariants(selectedIds, true);
                },
              ),
              BulkAction(
                labelKey: SalesUnitsKeys.bulkDeactivate,
                icon: AppIcons.block,
                permission: const Permission('catalog.manage'),
                confirm: (dialogContext, count) => showConfirmDialog(
                  dialogContext,
                  titleKey: SalesUnitsKeys.confirmBulkDeactivateTitle,
                  messageKey: SalesUnitsKeys.confirmBulkDeactivateMessage,
                  messageArgs: {'count': count.toString()},
                  severity: ConfirmDialogSeverity.warning,
                  impactKeys: [SalesUnitsKeys.confirmBulkDeactivateImpact],
                ),
                onRun: () async {
                  widget.cubit.setActiveVariants(selectedIds, false);
                },
              ),
            ],
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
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
