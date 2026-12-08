import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/components/chip_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/localization/descriptive_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/localization/attributes_keys.dart';

/// Secondary navigation inside the identity stage. Three short chips, so they
/// wrap instead of hiding behind a horizontal scroll.
class ProductDetailsStageGroups extends StatelessWidget {
  const ProductDetailsStageGroups({
    required this.selected,
    required this.blocks,
    required this.onSelected,
  });

  final ProductStageGroup? selected;
  final List<ProductBlockSpec> blocks;
  final void Function(ProductDetailsSection? section, String anchor) onSelected;

  @override
  Widget build(BuildContext context) {
    final selectedPalette = appChipSelectionPalette(context.ui.theme.colors);
    final groups = [
      ProductStageGroup.identity,
      ProductStageGroup.classification,
      ProductStageGroup.description,
      ProductStageGroup.attributes,
      ProductStageGroup.productType,
      ProductStageGroup.advanced,
    ];
    return Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.sm,
      children: [
        for (final group in groups)
          if (blocks.any((block) => block.stageGroup == group))
            ChoiceChip(
              label: AppText(
                _groupLabel(group),
                color: selected == group ? selectedPalette.foreground : null,
              ),
              selected: selected == group,
              selectedColor: selectedPalette.background,
              checkmarkColor: selectedPalette.checkmark,
              side: BorderSide(
                color: selected == group
                    ? selectedPalette.border
                    : context.ui.theme.colors.outlineVariant,
                width:
                    (selected == group
                            ? AppBorderWidth.thick
                            : AppBorderWidth.thin)
                        .of(context),
              ),
              onSelected: (_) {
                final first = blocks.firstWhere(
                  (block) => block.stageGroup == group,
                );
                onSelected(first.section, first.anchorId);
              },
            ),
      ],
    );
  }

  AppKey _groupLabel(ProductStageGroup group) => switch (group) {
    ProductStageGroup.identity => ProductDetailsShellKeys.identityGroup,
    ProductStageGroup.classification =>
      ProductDetailsShellKeys.classificationGroup,
    ProductStageGroup.description => ProductDescriptiveKeys.descriptionTitle,
    ProductStageGroup.attributes => ProductAttributesKeys.attributesTitle,
    ProductStageGroup.productType => ProductBasicKeys.productTypeLabel,
    ProductStageGroup.advanced => ProductDetailsShellKeys.advancedGroup,
  };
}
