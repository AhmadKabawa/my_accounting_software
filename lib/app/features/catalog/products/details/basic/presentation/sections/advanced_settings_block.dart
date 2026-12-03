import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class AdvancedSettingsBlock extends StatelessWidget {
  const AdvancedSettingsBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final header = BasicSections.ensure(scope).header;
    return BlocBuilder<ProductHeaderSection, ProductHeaderState>(
      bloc: header,
      builder: (context, state) {
        if (state.loading) return const AppSkeleton.tableRow(columns: 2);
        if (state.failure != null) {
          return Column(
            children: [
              InlineBanner(
                messageKey: state.failure!.messageKey,
                variant: InlineBannerVariant.error,
              ),
              AppButton(
                ProductBasicKeys.retry,
                variant: AppButtonVariant.text,
                onPressed: header.reload,
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              initialValue: state.slug,
              enabled: !scope.readOnly,
              labelKey: ProductBasicKeys.slugLabel,
              textDirection: TextDirection.ltr,
              onChanged: header.updateSlug,
            ),
            SizedBox(height: context.ui.spacing.md),
            AppText(ProductBasicKeys.authenticityLabel, type: AppTextType.labelMedium),
            SizedBox(height: context.ui.spacing.xs),
            AppChipSelect<String>(
              multiple: false,
              enabled: !scope.readOnly,
              selected: {state.authenticityStatus},
              options: [
                AppChipOption(value: 'original', label: ProductBasicKeys.original.tr(context: context)),
                AppChipOption(value: 'non_original', label: ProductBasicKeys.nonOriginal.tr(context: context)),
                AppChipOption(value: 'unknown', label: ProductBasicKeys.unknown.tr(context: context)),
              ],
              onChanged: (values) {
                if (values.isNotEmpty) {
                  header.updateAuthenticityStatus(values.first);
                }
              },
            ),
          ],
        );
      },
    );
  }
}
