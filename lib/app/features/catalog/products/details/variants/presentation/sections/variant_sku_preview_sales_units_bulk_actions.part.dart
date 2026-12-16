part of 'variant_sku_preview.dart';

extension _VariantsContentSalesUnitsBulkActions on _VariantsContentState {
  List<BulkAction> _buildVariantBulkActions({
    required BuildContext context,
    required VariantsSectionState state,
    required Set<String> selectedKeys,
    required Set<String?> selectedColorKeys,
    required void Function(SalesUnitsBulkOperationResult) showBulkResult,
  }) {
    return [
              if (selectedColorKeys.length == 1)
                BulkAction(
                  labelKey: ProductVariantsKeys.bulkRenameColor,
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
            ];
  }
}
