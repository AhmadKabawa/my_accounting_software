part of 'variant_matrix_panel.dart';

class _VariantMatrixPanelState extends State<VariantMatrixPanel> {
  static const _maxCombinations = 200;

  Future<void> _openGenerator() async {
    final selectedColorKeys = widget.colors.map((color) => color.key).toSet();
    final selectedSizes = widget.sizes.map((size) => size.id).toSet();
    var selectedUnitId = widget.selectedUnitId;
    ProductVariantsKeys? localError;
    var inherit = true;
    final selectedReferences = <MatrixReferenceKey, int>{};
    final inheritance = VariantMatrixInheritance.load(
      widget.productId,
      widget.rows,
    );

    await showAppFormDialog<bool>(
      context,
      (
        dialogContext,
      ) => FutureBuilder<Either<Failure, VariantMatrixInheritance>?>(
        future: inheritance,
        builder: (context, snapshot) => StatefulBuilder(
          builder: (context, setDialogState) {
            final combinationSummary = VariantCombinationCalculator.calculate(
              colors: widget.colors
                  .where((color) => selectedColorKeys.contains(color.key))
                  .toList(growable: false),
              sizes: widget.sizes
                  .where((size) => selectedSizes.contains(size.id))
                  .toList(growable: false),
              rows: widget.rows,
              limit: _maxCombinations,
            );
            final eligiblePairs = {
              for (final candidate in combinationSummary.candidates)
                '${candidate.color?.key ?? 'null'}:${candidate.size?.id ?? 'null'}',
            };
            final suggestions =
                VariantMatrixSuggestions.build(
                      productId: widget.productId,
                      modelCode: widget.modelCode,
                      colorOptions: widget.colors,
                      sizes: widget.sizes,
                      rows: widget.rows,
                      selectedColorKeys: selectedColorKeys,
                      selectedSizes: selectedSizes,
                    )
                    .where(
                      (suggestion) => eligiblePairs.contains(
                        '${suggestion.color?.key ?? 'null'}:${suggestion.size?.id ?? 'null'}',
                      ),
                    )
                    .toList(growable: false);
            final overLimit = combinationSummary.exceedsLimit;
            final references = snapshot.data?.fold((_) => null, (data) => data);
            final plan = references?.plan(suggestions);
            final waiting = snapshot.connectionState != ConnectionState.done;
            final canGenerate =
                suggestions.isNotEmpty &&
                !overLimit &&
                !waiting &&
                (!inherit || plan == null || plan.ready(selectedReferences));
            return AppFormDialog(
              titleKey: ProductVariantsKeys.generateVariantsTitle,
              subtitleKey: ProductVariantsKeys.generateVariantsDescription,
              saveLabelKey: ProductVariantsKeys.generateVariants,
              cancelLabelKey: ProductVariantsKeys.cancelGeneration,
              isEditing: false,
              dirty: false,
              requireDirtyToSave: false,
              saveEnabled: canGenerate,
              onSave: () async {
                final selection = [
                  for (final suggestion in suggestions)
                    (
                      colorKey: suggestion.color?.key,
                      sizeId: suggestion.size?.id,
                      sku: suggestion.existing?.isSkuManual == true
                          ? suggestion.existing!.sku
                          : '',
                    ),
                ];
                final preflight = widget.onPreflightSelection;
                if (preflight != null) {
                  final accepted = await preflight(
                    selection,
                    inheritance: inherit && plan != null
                        ? plan.copies(
                            selectedReferences,
                            ProductVariantsKeys.inheritReason.tr(
                              context: context,
                            ),
                          )
                        : const {},
                  );
                  if (!dialogContext.mounted) return;
                  if (!accepted) {
                    setDialogState(() {
                      localError = ProductVariantsKeys.skuPreflightFailed;
                    });
                    return;
                  }
                } else {
                  widget.onSelectionChanged(selection);
                }
                widget.onUnitChanged(selectedUnitId);
                Navigator.of(dialogContext).pop(true);
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (localError != null) ...[
                    InlineBanner(
                      messageKey: localError!,
                      variant: InlineBannerVariant.error,
                    ),
                    SizedBox(height: context.ui.spacing.xs),
                  ],
                  AppText(
                    ProductVariantsKeys.selectedColors,
                    type: AppTextType.labelMedium,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  if (widget.colors.isEmpty)
                    const AppText(ProductVariantsKeys.noColors)
                  else
                    AppChipSelect<String>(
                      options: [
                        for (final color in widget.colors)
                          AppChipOption(value: color.key, label: color.name),
                      ],
                      selected: selectedColorKeys,
                      onChanged: (value) => setDialogState(() {
                        selectedColorKeys
                          ..clear()
                          ..addAll(value);
                      }),
                    ),
                  SizedBox(height: context.ui.spacing.md),
                  AppText(
                    ProductVariantsKeys.selectedSizes,
                    type: AppTextType.labelMedium,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  if (widget.sizes.isEmpty)
                    const AppText(ProductVariantsKeys.noSizes)
                  else
                    AppChipSelect<int>(
                      options: [
                        for (final size in widget.sizes)
                          AppChipOption(value: size.id, label: size.name),
                      ],
                      selected: selectedSizes,
                      onChanged: (value) => setDialogState(() {
                        selectedSizes
                          ..clear()
                          ..addAll(value);
                      }),
                    ),
                  SizedBox(height: context.ui.spacing.md),
                  VariantMatrixUnitPicker(
                    units: widget.units,
                    selectedUnitId: selectedUnitId,
                    enabled: widget.enabled,
                    onChanged: (value) =>
                        setDialogState(() => selectedUnitId = value),
                  ),
                  if (waiting)
                    const AppLoadingIndicator()
                  else if (snapshot.hasError || snapshot.data?.isLeft() == true)
                    const InlineBanner(
                      messageKey: ProductVariantsKeys.inheritUnavailable,
                    )
                  else if (plan != null)
                    VariantMatrixInheritanceFields(
                      plan: plan,
                      enabled: inherit,
                      selected: selectedReferences,
                      onToggle: (value) =>
                          setDialogState(() => inherit = value),
                      onSelect: (key, value) => setDialogState(() {
                        if (value == null) {
                          selectedReferences.remove(key);
                        } else {
                          selectedReferences[key] = value;
                        }
                      }),
                    ),
                  SizedBox(height: context.ui.spacing.md),
                  AppText.raw(
                    '${ProductVariantsKeys.generationCount.tr(context: context)}: ${combinationSummary.totalToGenerate} / $_maxCombinations',
                    type: AppTextType.labelMedium,
                  ),
                  if (overLimit) ...[
                    SizedBox(height: context.ui.spacing.xs),
                    const InlineBanner(
                      messageKey: ProductVariantsKeys.generationLimitReached,
                      variant: InlineBannerVariant.error,
                    ),
                  ],
                  if (suggestions.isEmpty) ...[
                    SizedBox(height: context.ui.spacing.xs),
                    const AppText(ProductVariantsKeys.noSelectedCombinations),
                  ],
                  if (suggestions.isNotEmpty) ...[
                    SizedBox(height: context.ui.spacing.sm),
                    AppText(
                      ProductVariantsKeys.skuPreview,
                      type: AppTextType.labelMedium,
                    ),
                    SizedBox(height: context.ui.spacing.xs),
                    for (final suggestion in suggestions.take(12))
                      Padding(
                        padding: EdgeInsets.only(bottom: context.ui.spacing.xs),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText.raw(
                              '${suggestion.color?.name ?? ProductVariantsKeys.noColor.tr(context: context)} / ${suggestion.size?.name ?? ProductVariantsKeys.noSize.tr(context: context)} — ${suggestion.sku}',
                              type: AppTextType.bodySmall,
                            ),
                            AppText.raw(
                              suggestion.status.tr(context: context),
                              type: AppTextType.bodySmall,
                              color: context.ui.theme.colors.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    if (suggestions.length > 12)
                      AppText.raw(
                        '+${suggestions.length - 12}',
                        type: AppTextType.bodySmall,
                        color: context.ui.theme.colors.onSurfaceVariant,
                      ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
      sheetOnTablet: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.requiresVariantOptionValues) {
      return const InlineBanner(
        messageKey: ProductVariantsKeys.requiredOptionValuesUnsupported,
        variant: InlineBannerVariant.error,
      );
    }
    if (!widget.enabled) {
      return const AppText(ProductVariantsKeys.matrixReadOnly);
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppButton(
        widget.actionLabelKey,
        onPressed: _openGenerator,
        variant: AppButtonVariant.primary,
      ),
    );
  }
}
