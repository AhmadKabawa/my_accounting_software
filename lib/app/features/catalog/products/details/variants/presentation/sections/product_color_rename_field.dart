import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../localization/variants_keys.dart';

class ProductColorRenameField extends StatelessWidget {
  const ProductColorRenameField({
    super.key,
    required this.controller,
    required this.enabled,
    required this.savedColor,
    required this.onSubmitted,
    this.errorKey,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool savedColor;
  final VoidCallback onSubmitted;
  final AppKey? errorKey;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: controller,
            labelKey: ProductVariantsKeys.productColorName,
            enabled: enabled,
            onChanged: (_) => onSubmitted(),
            textInputAction: TextInputAction.done,
            onSubmitted: onSubmitted,
          ),
          if (savedColor) ...[
            SizedBox(height: context.ui.spacing.xs),
            AppText(
              ProductVariantsKeys.savedColorRenameNote,
              type: AppTextType.bodySmall,
            ),
          ],
          if (errorKey != null) ...[
            SizedBox(height: context.ui.spacing.xs),
            InlineBanner(
              messageKey: errorKey!,
              variant: InlineBannerVariant.error,
            ),
          ],
        ],
      );
}
