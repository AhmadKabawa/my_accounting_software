import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../domain/product_context.dart';
import 'product_task_keys.dart';

class ProductIdentityStrip extends StatelessWidget {
  const ProductIdentityStrip({super.key, required this.product});
  final ProductContext product;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: context.ui.spacing.xs,
    children: [
      AppText.raw(product.name, type: AppTextType.titleMedium),
      if (product.modelCode case final code?)
        AppText.raw(code, type: AppTextType.codeMono),
      AppText.raw(
        ProductTaskKeys.dimensions.tr(
          context: context,
          namedArgs: {
            'colors': product.colors.length.toString(),
            'sizes': product.sizes.length.toString(),
            'active': product.activeCount.toString(),
            'inactive': product.inactiveCount.toString(),
          },
        ),
        type: AppTextType.bodyMedium,
      ),
      if (product.colors.isNotEmpty)
        AppText.raw(
          product.colors.map((c) => c.name).join(' · '),
          type: AppTextType.bodySmall,
        ),
      if (product.sizes.isNotEmpty)
        AppText.raw(
          product.sizes.map((s) => s.name).join(' · '),
          type: AppTextType.bodySmall,
        ),
    ],
  );
}
