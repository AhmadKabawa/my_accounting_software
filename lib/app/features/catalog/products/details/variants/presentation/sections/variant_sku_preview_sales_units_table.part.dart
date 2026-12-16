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
              if (selectedColorKeys.length == 1)
                BulkAction(
                  labelKey: ProductVariantsKeys.renameColorConfirmAction,
                  icon: AppIcons.colors,
                  permission: const Permission('catalog.manage'),
                  onRun: () async {
                    final colorKey = selectedColorKeys.single!;
                    final colorMatches =
                        state.colors.where((item) => item.key == colorKey);
                    if (colorMatches.isEmpty) return;
                    final color = colorMatches.first;
                    final controller = TextEditingController(text: color.name);
                    AppKey? errorKey;
                    try {
                      await showAppFormDialog<void>(
                        context,
                        (dialogContext) => StatefulBuilder(
                          builder: (context, setDialogState) => AppFormDialog(
                            titleKey: ProductVariantsKeys.productColorName,
                            saveLabelKey: ProductVariantsKeys.renameColorConfirmAction,
                            isEditing: true,
                            dirty: controller.text.trim() != color.name,
                            saveEnabled: controller.text.trim().isNotEmpty &&
                                controller.text.trim() != color.name,
                            onSave: () async {
                              if (color.id != null) {
                                final confirmed = await showConfirmDialog(
                                  dialogContext,
                                  titleKey: ProductVariantsKeys.renameColorConfirmTitle,
                                  messageKey: ProductVariantsKeys.renameColorConfirmMessage,
                                  messageArgs: {
                                    'count': widget.cubit.state.rows
                                        .where((row) =>
                                            (color.id != null &&
                                                row.productColorId == color.id) ||
                                            (color.tempId != null &&
                                                row.productColorTempId == color.tempId))
                                        .length
                                        .toString(),
                                  },
                                  severity: ConfirmDialogSeverity.warning,
                                  confirmLabelKey:
                                      ProductVariantsKeys.renameColorConfirmAction,
                                );
                                if (!confirmed) return;
                              }
                              errorKey = widget.cubit.renameColor(
                                colorKey,
                                controller.text,
                              );
                              if (errorKey == null) {
                                Navigator.of(dialogContext).pop();
                              } else {
                                setDialogState(() {});
                              }
                            },
                            child: ProductColorRenameField(
                              controller: controller,
                              enabled: true,
                              savedColor: color.id != null,
                              errorKey: errorKey,
                              onSubmitted: () => setDialogState(() {}),
                            ),
                          ),
                        ),
                        sheetOnTablet: true,
                      );
                    } finally {
                      controller.dispose();
                    }
                  },
                ),
              BulkAction(
                labelKey: SalesUnitsKeys.bulkSetUnit,
                icon: AppIcons.star,
                permission: const Permission('catalog.manage'),
                onRun: () async {
                  var selectedUnitId = widget.cubit.state.selectedUnitId;
                  await showAppFormDialog<void>(
                    context,
                    (dialogContext) => StatefulBuilder(
                      builder: (context, setDialogState) => AppFormDialog(
                        titleKey: SalesUnitsKeys.bulkSetUnitTitle,
                        subtitleKey: SalesUnitsKeys.bulkSetUnitDescription,
                        saveLabelKey: SalesUnitsKeys.bulkSetUnit,
                        isEditing: false,
                        dirty: selectedUnitId != null,
                        requireDirtyToSave: false,
                        saveEnabled: selectedUnitId != null,
                        onSave: () async {
                          if (selectedUnitId == null) return;
                          showBulkResult(
                            widget.cubit.setUnitRows(selectedKeys, selectedUnitId!),
                          );
                          Navigator.of(dialogContext).pop();
                        },
                        child: VariantMatrixUnitPicker(
                          units: widget.cubit.state.units,
                          selectedUnitId: selectedUnitId,
                          enabled: true,
                          onChanged: (value) => setDialogState(
                            () => selectedUnitId = value,
                          ),
                        ),
                      ),
                    ),
                    sheetOnTablet: true,
                  );
                },
              ),
              BulkAction(
                labelKey: SalesUnitsKeys.bulkSetColor,
                icon: AppIcons.colors,
                permission: const Permission('catalog.manage'),
                onRun: () async {
                  final colors = widget.cubit.state.colors
                      .where((color) => color.id != null)
                      .toList(growable: false);
                  if (colors.isEmpty) return;
                  var selectedColorId = colors.first.id;
                  await showAppFormDialog<void>(
                    context,
                    (dialogContext) => StatefulBuilder(
                      builder: (context, setDialogState) => AppFormDialog(
                        titleKey: SalesUnitsKeys.bulkSetColorTitle,
                        subtitleKey: SalesUnitsKeys.bulkSetColorDescription,
                        saveLabelKey: SalesUnitsKeys.bulkSetColor,
                        isEditing: false,
                        dirty: selectedColorId != null,
                        requireDirtyToSave: false,
                        saveEnabled: selectedColorId != null,
                        onSave: () async {
                          final colorId = selectedColorId;
                          if (colorId == null) return;
                          showBulkResult(
                            widget.cubit.setColorRows(
                              selectedKeys,
                              'id:$colorId',
                            ),
                          );
                          Navigator.of(dialogContext).pop();
                        },
                        child: LocalLookupPickerField(
                          spec: LookupFieldSpecs.color,
                          items: [
                            for (final color in colors)
                              CatalogLookup(
                                id: color.id!,
                                name: color.name,
                              ),
                          ],
                          value: selectedColorId == null
                              ? const []
                              : [selectedColorId!],
                          readOnly: false,
                          onChanged: (values) => setDialogState(
                            () => selectedColorId =
                                values.isEmpty ? null : values.first,
                          ),
                        ),
                      ),
                    ),
                    sheetOnTablet: true,
                  );
                },
              ),
              BulkAction(
                labelKey: SalesUnitsKeys.bulkSetSize,
                icon: AppIcons.units,
                permission: const Permission('catalog.manage'),
                onRun: () async {
                  final sizes = widget.cubit.state.sizes;
                  if (sizes.isEmpty) return;
                  var selectedSizeId = sizes.first.id;
                  await showAppFormDialog<void>(
                    context,
                    (dialogContext) => StatefulBuilder(
                      builder: (context, setDialogState) => AppFormDialog(
                        titleKey: SalesUnitsKeys.bulkSetSizeTitle,
                        subtitleKey: SalesUnitsKeys.bulkSetSizeDescription,
                        saveLabelKey: SalesUnitsKeys.bulkSetSize,
                        isEditing: false,
                        dirty: selectedSizeId != null,
                        requireDirtyToSave: false,
                        saveEnabled: selectedSizeId != null,
                        onSave: () async {
                          final sizeId = selectedSizeId;
                          if (sizeId == null) return;
                          showBulkResult(
                            widget.cubit.setSizeRows(selectedKeys, sizeId),
                          );
                          Navigator.of(dialogContext).pop();
                        },
                        child: LocalLookupPickerField(
                          spec: LookupFieldSpecs.size.copyWith(
                            selectionMode: LookupFieldSelectionMode.single,
                            clearable: false,
                          ),
                          items: [
                            for (final size in sizes)
                              CatalogLookup(
                                id: size.id,
                                name: size.name,
                                code: size.code,
                              ),
                          ],
                          value: [selectedSizeId],
                          readOnly: false,
                          onChanged: (values) => setDialogState(
                            () {
                              if (values.isNotEmpty) {
                                selectedSizeId = values.first;
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    sheetOnTablet: true,
                  );
                },
              ),
              BulkAction(
                labelKey: SalesUnitsKeys.bulkRegenerateIdentifiers,
                icon: AppIcons.star,
                permission: const Permission('catalog.manage'),
                confirm: (dialogContext, count) => showConfirmDialog(
                  dialogContext,
                  titleKey: SalesUnitsKeys.confirmBulkRegenerateIdentifiersTitle,
                  messageKey: SalesUnitsKeys.confirmBulkRegenerateIdentifiersMessage,
                  messageArgs: {'count': count.toString()},
                  severity: ConfirmDialogSeverity.warning,
                  impactKeys: [SalesUnitsKeys.confirmBulkRegenerateIdentifiersImpact],
                ),
                onRun: () async {
                  showBulkResult(
                    widget.cubit.regenerateAutomaticIdentifiers(selectedKeys),
                  );
                },
              ),
              BulkAction(
                labelKey: SalesUnitsKeys.bulkActivate,
                icon: AppIcons.restore,
                permission: const Permission('catalog.manage'),
                onRun: () async {
                  showBulkResult(widget.cubit.setActiveRows(selectedKeys, true));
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
                  showBulkResult(widget.cubit.setActiveRows(selectedKeys, false));
                },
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
