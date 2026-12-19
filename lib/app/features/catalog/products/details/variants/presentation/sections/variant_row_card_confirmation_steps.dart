import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';

class VariantColorRenameConfirmation extends StatelessWidget {
  const VariantColorRenameConfirmation({
    super.key,
    required this.count,
    required this.onConfirm,
    required this.onCancel,
  });

  final int count;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(height: context.ui.spacing.xs),
      InlineBanner(
        messageKey: ProductVariantsKeys.renameColorConfirmMessage,
        messageArgs: {'count': count.toString()},
        variant: InlineBannerVariant.warning,
      ),
      Wrap(
        spacing: context.ui.spacing.sm,
        children: [
          AppButton(
            ProductVariantsKeys.renameColorConfirmAction,
            onPressed: onConfirm,
          ),
          AppButton(
            ProductVariantsKeys.cancelGeneration,
            variant: AppButtonVariant.outlined,
            onPressed: onCancel,
          ),
        ],
      ),
    ],
  );
}

class VariantSavedSkuConfirmation extends StatelessWidget {
  const VariantSavedSkuConfirmation({
    super.key,
    required this.onConfirm,
    required this.onCancel,
  });

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InlineBanner(
        messageKey: ProductVariantsKeys.confirmSavedSkuMessage,
        variant: InlineBannerVariant.warning,
      ),
      AppText(ProductVariantsKeys.confirmSavedSkuImpact),
      Wrap(
        spacing: context.ui.spacing.sm,
        children: [
          AppButton(
            ProductVariantsKeys.confirmSavedSkuAction,
            onPressed: onConfirm,
          ),
          AppButton(
            ProductVariantsKeys.cancelGeneration,
            variant: AppButtonVariant.outlined,
            onPressed: onCancel,
          ),
        ],
      ),
    ],
  );
}
