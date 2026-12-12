import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/components/chip_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

/// Secondary navigation for variants and their associated barcode records.
class ProductDetailsSalesNavigation extends StatelessWidget {
  const ProductDetailsSalesNavigation({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final ProductDetailsLocation selected;
  final ValueChanged<ProductDetailsLocation> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = appChipSelectionPalette(context.ui.theme.colors);
    final options = <({
      ProductDetailsLocation location,
      AppKey label,
    })>[
      (
        location: const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
        ),
        label: ProductDetailsShellKeys.variantsLabel,
      ),
      (
        location: const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.barcodes,
        ),
        label: ProductDetailsShellKeys.barcodesTab,
      ),
      (
        location: const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
        label: ProductDetailsShellKeys.pricingTab,
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
        child: Row(
          children: [
            for (final option in options)
              Padding(
                padding: context.ui.padding.directional(end: AppSpacing.sm),
                child: ChoiceChip(
                  label: AppText(
                    option.label,
                    color: selected == option.location
                        ? palette.foreground
                        : null,
                  ),
                  selected: selected == option.location,
                  selectedColor: palette.background,
                  checkmarkColor: palette.checkmark,
                  side: BorderSide(
                    color: selected == option.location
                        ? palette.border
                        : context.ui.theme.colors.outlineVariant,
                    width:
                        (selected == option.location
                                ? AppBorderWidth.thick
                                : AppBorderWidth.thin)
                            .of(context),
                  ),
                  onSelected: (_) => onSelected(option.location),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
