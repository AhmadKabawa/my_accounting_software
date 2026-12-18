part of 'product_color_composer_parts.dart';

/// One color inside a part: swatch and picker on the first line, share, star
/// and remove on the second. Typing a share rebalances its siblings.
class ProductColorComponentRow extends StatelessWidget {
  const ProductColorComponentRow({
    super.key,
    required this.parts,
    required this.part,
    required this.draft,
    required this.componentIndex,
    required this.references,
    required this.cubit,
    required this.canManage,
    required this.busy,
    required this.lockRemoval,
    required this.onMutate,
    required this.onSuggestName,
    required this.onError,
  });

  final List<ProductColorPartDraft> parts;
  final ProductColorPartDraft part;
  final ProductColorComponentDraft draft;
  final int componentIndex;
  final List<ProductColorReference> references;
  final ProductColorsCubit cubit;
  final bool canManage;
  final bool busy;
  final bool lockRemoval;
  final ValueChanged<VoidCallback> onMutate;
  final VoidCallback onSuggestName;
  final ValueChanged<AppKey> onError;

  bool get _preserveInactive =>
      draft.reference?.isActive == false &&
      draft.original?.isActive == false &&
      draft.reference?.id == draft.original?.colorId;

  CatalogLookup? get _selected {
    if (draft.reference != null) {
      return CatalogLookup(
        id: draft.reference!.id,
        name: draft.reference!.name,
        code: draft.reference!.code,
      );
    }
    if (draft.original != null) {
      return CatalogLookup(
        id: draft.original!.colorId,
        name: draft.original!.colorName,
      );
    }
    return null;
  }

  void _onPercentChanged(String text) {
    final typed = int.tryParse(text);
    if (typed == null || typed < 1 || part.components.length < 2) {
      onMutate(() {});
      return;
    }
    onMutate(() {
      final next = ProductColorPercentages.rebalance(
        readPercentages(part),
        componentIndex,
        typed,
      );
      applyPercentages(part, next);
    });
  }

  void _makePrimary() {
    onMutate(() {
      for (final currentPart in parts) {
        for (final component in currentPart.components) {
          component.isPrimary = false;
        }
      }
      draft.isPrimary = true;
    });
  }

  void _remove() {
    onMutate(() {
      draft.dispose();
      part.components.removeAt(componentIndex);
      renormalize(part);
      syncPrimary(parts);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final editable = canManage && !busy && !_preserveInactive;
    final inactive =
        draft.reference?.isActive == false ||
        (draft.reference == null && draft.original?.isActive == false);
    final hex = draft.reference?.hex;
    final swatchColor = _colorOf(hex);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (swatchColor != null)
              AppColorSwatch(hex: hex!)
            else
              SizedBox.square(
                dimension: AppComponentSize.small.of(context),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                ),
              ),
            SizedBox(width: ui.spacing.sm),
            Expanded(child: _buildPicker(context)),
          ],
        ),
        SizedBox(height: ui.spacing.xs),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: draft.percentageController,
                labelKey: ProductColorsKeys.percentageLabel,
                enabled: editable,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textDirection: TextDirection.ltr,
                onChanged: _onPercentChanged,
              ),
            ),
            Tooltip(
              message: ProductColorsKeys.makePrimary.tr(context: context),
              child: Semantics(
                label: ProductColorsKeys.makePrimary.tr(context: context),
                button: true,
                child: AppButton.raw(
                  '',
                  icon: draft.isPrimary ? AppIcons.star : AppIcons.starOutline,
                  size: AppButtonSize.small,
                  variant: draft.isPrimary
                      ? AppButtonVariant.primary
                      : AppButtonVariant.secondary,
                  onPressed: editable && !draft.isPrimary ? _makePrimary : null,
                ),
              ),
            ),
            if (part.components.length > 1)
              Tooltip(
                message:
                    (lockRemoval
                            ? ProductColorsKeys.usedByVariant
                            : ProductColorsKeys.removeComponent)
                        .tr(context: context),
                child: Semantics(
                  label: ProductColorsKeys.removeComponent.tr(context: context),
                  button: true,
                  child: AppButton.raw(
                    '',
                    icon: AppIcons.close,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed: canManage && !busy && !lockRemoval
                        ? _remove
                        : null,
                  ),
                ),
              ),
          ],
        ),
        if (draft.reference?.code != null && draft.reference!.code!.isNotEmpty)
          Directionality(
            textDirection: TextDirection.ltr,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppText.raw(
                draft.reference!.code!,
                type: AppTextType.codeMono,
              ),
            ),
          ),
        if (inactive) ...[
          AppText(ProductColorsKeys.inactive, type: AppTextType.labelSmall),
          if (_preserveInactive)
            AppText(
              ProductColorsKeys.inactivePreserved,
              type: AppTextType.bodySmall,
            ),
        ],
      ],
    );
  }

  Widget _buildPicker(BuildContext context) => ProductColorReferencePicker(
    draft: draft,
    selected: _selected,
    preserveInactive: _preserveInactive,
    references: references,
    cubit: cubit,
    canManage: canManage,
    busy: busy,
    onMutate: onMutate,
    onSuggestName: onSuggestName,
    onError: onError,
  );
}
