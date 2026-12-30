import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_product_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../localization/purchase_entry_keys.dart';

/// The cashier card shows model codes here. A purchase cost belongs to the
/// selected invoice currency and variant, never to the product cover.
class PurchaseCatalogCards extends StatelessWidget {
  const PurchaseCatalogCards({
    super.key,
    required this.products,
    required this.inInvoice,
    required this.split,
    required this.onSelect,
  });

  final List<PurchaseProductOption> products;
  final Set<int> inInvoice, split;
  final ValueChanged<PurchaseProductOption>? onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final gap = context.ui.spacing.sm;
      final target = AppComponentSize.gridTileWidth.of(context);
      final columns = ((bounds.maxWidth + gap) / (target + gap))
          .round()
          .clamp(1, double.infinity);
      final width = (bounds.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final product in products)
            SizedBox(
              key: ValueKey('purchase.product.${product.id}'),
              width: width,
              child: _tile(context, product),
            ),
        ],
      );
    },
  );

  Widget _tile(BuildContext context, PurchaseProductOption product) {
    final scheme = Theme.of(context).colorScheme;
    final existing = inInvoice.contains(product.id);
    final locked = split.contains(product.id);
    final select = onSelect;
    final open = select == null || locked ? null : () => select(product);
    final code = product.modelCode;
    return AppProductCard(
      layout: ProductCardLayout.images,
      onTap: open,
      media: ColoredBox(
        color: scheme.surfaceContainerLow,
        child: product.imageUrl != null
            ? AppImage.network(
                product.imageUrl!,
                semanticsLabel: product.name,
                fit: BoxFit.contain,
              )
            : const Center(child: AppIcon(AppIcons.image, size: AppIconSize.lg)),
      ),
      title: Tooltip(
        message: product.name,
        child: AppText.raw(
          product.name,
          type: AppTextType.titleSmall,
          maxLines: 1,
          useEllipsis: true,
        ),
      ),
      price: AppText.raw(
        code ?? '',
        type: AppTextType.bodySmall,
        maxLines: 1,
        useEllipsis: true,
      ),
      status: locked
          ? const AppText(PurchaseEntryKeys.splitWarehouses, type: AppTextType.bodySmall)
          : const SizedBox.shrink(),
      accessory: existing ? const AppIcon(AppIcons.check) : null,
      action: AppButton(
        existing ? PurchaseEntryKeys.inInvoice : PurchaseEntryKeys.addProduct,
        size: AppButtonSize.small,
        variant: existing ? AppButtonVariant.secondary : AppButtonVariant.primary,
        icon: existing ? AppIcons.edit : AppIcons.add,
        expand: true,
        onPressed: open,
      ),
    );
  }
}
