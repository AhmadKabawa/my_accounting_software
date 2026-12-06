import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/components/chip_theme.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';

/// Secondary navigation for the two editors that share the configuration stage.

class ProductDetailsConfigurationNavigation extends StatelessWidget {
  const ProductDetailsConfigurationNavigation({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final ProductDetailsTab selected;
  final ValueChanged<ProductDetailsTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = appChipSelectionPalette(context.ui.theme.colors);
    final options = <({ProductDetailsTab tab, AppKey label})>[
      (
        tab: ProductDetailsTab.colors,
        label: ProductDetailsShellKeys.configurationColorsTab,
      ),
      (
        tab: ProductDetailsTab.sizes,
        label: ProductDetailsShellKeys.configurationSizesTab,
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
                    color: selected == option.tab
                        ? palette.foreground
                        : null,
                  ),
                  selected: selected == option.tab,
                  selectedColor: palette.background,
                  checkmarkColor: palette.checkmark,
                  side: BorderSide(
                    color: selected == option.tab
                        ? palette.border
                        : context.ui.theme.colors.outlineVariant,
                    width: (selected == option.tab
                            ? AppBorderWidth.thick
                            : AppBorderWidth.thin)
                        .of(context),
                  ),
                  onSelected: (_) => onSelected(option.tab),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
