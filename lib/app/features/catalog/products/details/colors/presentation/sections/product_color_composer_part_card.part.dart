part of 'product_color_composer_parts.dart';

/// One part of the product: optional name, its colors, and an add-color action.
class ProductColorPartCard extends StatelessWidget {
  const ProductColorPartCard({
    super.key,
    required this.parts,
    required this.index,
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
  final int index;
  final List<ProductColorReference> references;
  final ProductColorsCubit cubit;
  final bool canManage;
  final bool busy;
  final bool lockRemoval;
  final ValueChanged<VoidCallback> onMutate;
  final VoidCallback onSuggestName;
  final ValueChanged<AppKey> onError;

  bool get _editable => canManage && !busy;

  void _addColor(ProductColorPartDraft part) {
    onMutate(() {
      part.components.add(ProductColorComponentDraft());
      applyPercentages(
        part,
        ProductColorPercentages.equal(part.components.length),
      );
      syncPrimary(parts);
    });
  }

  String? _copyPartName(BuildContext context, String sourceName) {
    if (sourceName.isEmpty) return null;
    final suffix = ProductColorsKeys.copyNameSuffix.tr(context: context);
    final existing = parts
        .map((part) => part.nameController.text.trim().toLowerCase())
        .toSet();
    var candidate = '$sourceName ($suffix)';
    var sequence = 2;
    while (existing.contains(candidate.toLowerCase())) {
      candidate = '$sourceName ($suffix $sequence)';
      sequence++;
    }
    return candidate;
  }

  void _duplicatePart(BuildContext context, ProductColorPartDraft source) {
    final sourceName = source.nameController.text.trim();
    final copy = ProductColorPartDraft(
      name: _copyPartName(context, sourceName),
      components: [
        for (final component in source.components)
          ProductColorComponentDraft(
            reference: component.reference?.isActive == true
                ? component.reference
                : null,
            // A repeated part creates new links; inactive historical links
            // cannot be copied as new references.
            original: null,
            isPrimary: false,
            percentage:
                int.tryParse(component.percentageController.text) ?? 100,
          ),
      ],
    );
    onMutate(() {
      parts.insert(index + 1, copy);
      syncPrimary(parts);
    });
  }

  void _removePart(int partIndex) {
    onMutate(() {
      parts[partIndex].dispose();
      parts.removeAt(partIndex);
      syncPrimary(parts);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final part = parts[index];
    final multi = parts.length > 1;
    return Container(
      padding: EdgeInsets.all(ui.spacing.md),
      decoration: BoxDecoration(
        borderRadius: ui.radius.lg,
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: part.nameController,
                  labelKey: ProductColorsKeys.partNameLabel,
                  enabled: _editable,
                  onChanged: (_) => onMutate(() {}),
                ),
              ),
              if (_editable)
                AppButton(
                  ProductColorsKeys.duplicatePart,
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.small,
                  onPressed: () => _duplicatePart(context, part),
                ),
              if (multi)
                Tooltip(
                  message:
                      (lockRemoval
                              ? ProductColorsKeys.usedByVariant
                              : ProductColorsKeys.removePart)
                          .tr(context: context),
                  child: Semantics(
                    label: ProductColorsKeys.removePart.tr(context: context),
                    button: true,
                    child: AppButton.raw(
                      '',
                      icon: AppIcons.delete,
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.secondary,
                      onPressed: _editable && !lockRemoval
                          ? () => _removePart(index)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: ui.spacing.sm),
          for (var c = 0; c < part.components.length; c++) ...[
            ProductColorComponentRow(
              parts: parts,
              part: part,
              draft: part.components[c],
              componentIndex: c,
              references: references,
              cubit: cubit,
              canManage: canManage,
              busy: busy,
              lockRemoval: lockRemoval,
              onMutate: onMutate,
              onSuggestName: onSuggestName,
              onError: onError,
            ),
            SizedBox(height: ui.spacing.sm),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              key: ValueKey<String>('product-color-part-add-component-$index'),
              ProductColorsKeys.addComponent,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.small,
              onPressed: _editable ? () => _addColor(part) : null,
            ),
          ),
        ],
      ),
    );
  }
}
