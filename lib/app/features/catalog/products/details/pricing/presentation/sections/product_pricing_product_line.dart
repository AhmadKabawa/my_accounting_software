import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_profile.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';
import '../../domain/product_price_rollups.dart';
import '../localization/product_pricing_keys.dart';

class ProductPricingProductLine extends StatefulWidget {
  const ProductPricingProductLine({
    super.key,
    required this.productId,
    required this.priceList,
    required this.variants,
    required this.details,
    this.onOpenScope,
  });

  final int productId;
  final ProductPricingPriceList? priceList;
  final List<ProductVariantPricing> variants;
  final Widget details;
  final ValueChanged<Set<int>>? onOpenScope;

  @override
  State<ProductPricingProductLine> createState() =>
      _ProductPricingProductLineState();
}

class _ProductPricingProductLineState extends State<ProductPricingProductLine> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final list = widget.priceList;
    final rollups = list == null
        ? const <ProductRollup>[]
        : buildProductPriceRollups(
            productId: widget.productId,
            priceListId: list.id,
            variants: widget.variants,
          );
    final openScope = widget.onOpenScope;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        AppCard(
          child: ProductLine(
            profile: ProductLineProfile.pricing,
            identity: list == null
                ? const AppText(ProductPricingKeys.priceList)
                : AppText.raw(list.name, type: AppTextType.titleSmall),
            rollups: rollups,
            unavailable: list == null,
            expanded: _expanded,
            onToggle: () => setState(() => _expanded = !_expanded),
            showAllMeasures: _expanded,
            showDetailsKey: ProductTaskKeys.showPriceDetails,
            hideDetailsKey: ProductTaskKeys.hidePriceDetails,
            actionForMeasure: openScope == null
                ? null
                : (row) => row.variantIds.isEmpty
                      ? null
                      : () => openScope(row.variantIds),
          ),
        ),
        if (_expanded) widget.details,
      ],
    );
  }
}
