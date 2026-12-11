import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/localization/shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';

/// Secondary navigation inside the identity stage. The ordered chips wrap
/// instead of hiding behind a horizontal scroll.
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
    final groups = [
      ProductStageGroup.identity,
      ProductStageGroup.classification,
      ProductStageGroup.description,
      ProductStageGroup.attributes,
    ];
    final availableGroups = groups
        .where((group) => blocks.any((block) => block.stageGroup == group))
        .toList(growable: false);
    return AppChipSelect<ProductStageGroup>(
      multiple: false,
      options: [
        for (final group in availableGroups)
          AppChipOption(
            value: group,
            label: _groupLabel(group).tr(context: context),
          ),
      ],
      selected: selected == null ? const <ProductStageGroup>{} : {selected!},
      onChanged: (values) {
        if (values.isEmpty) return;
        final group = values.first;
        final ordered = blocks.toList()
          ..sort((left, right) => left.order.compareTo(right.order));
        final first = ordered.firstWhere((block) => block.stageGroup == group);
        onSelected(first.section, first.anchorId);
      },
    );
  }

  AppKey _groupLabel(ProductStageGroup group) => switch (group) {
    ProductStageGroup.identity => ProductDetailsShellKeys.identityGroup,
    ProductStageGroup.classification => ProductBasicKeys.categoriesLabel,
    ProductStageGroup.description => ProductBasicKeys.descriptionGroup,
    ProductStageGroup.attributes => ProductBasicKeys.attributesGroup,

  };
}
