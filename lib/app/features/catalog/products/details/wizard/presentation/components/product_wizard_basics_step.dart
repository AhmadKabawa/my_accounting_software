import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';

class ProductWizardBasicsStep extends StatelessWidget {
  const ProductWizardBasicsStep({
    super.key,
    required this.state,
    required this.wizard,
    required this.nameController,
    required this.modelCodeController,
    required this.descriptionController,
    required this.types,
    required this.brands,
    required this.countries,
  });

  final ProductWizardState state;
  final ProductWizardCubit wizard;
  final TextEditingController nameController;
  final TextEditingController modelCodeController;
  final TextEditingController descriptionController;
  final LookupPickerCubit types;
  final LookupPickerCubit brands;
  final LookupPickerCubit countries;

  Widget _fieldPair(BuildContext context, Widget first, Widget second) =>
      LayoutBuilder(
        builder: (context, constraints) {
          if (context.ui.screen.isMobile) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                first,
                SizedBox(height: context.ui.spacing.md),
                second,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              SizedBox(width: context.ui.spacing.md),
              Expanded(child: second),
            ],
          );
        },
      );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(ProductWizardKeys.basicStep, type: AppTextType.titleMedium),
      SizedBox(height: context.ui.spacing.md),
      AppTextField(
        enabled: !state.isBusy,
        controller: nameController,
        labelKey: ProductWizardKeys.name,
        inputFormatters: [LengthLimitingTextInputFormatter(250)],
        onChanged: wizard.updateName,
      ),
      SizedBox(height: context.ui.spacing.md),
      _fieldPair(
        context,
        LookupSinglePickerField(
          spec: LookupFieldSpecs.productType.copyWith(
            labelKey: ProductWizardKeys.productType,
            quickAddLabelKey: ProductWizardKeys.addNew,
          ),
          cubit: types,
          selectedId: state.productTypeId,
          selectedName: state.productTypeName,
          enabled: !state.isBusy,
          loadErrorFallbackKey: ProductWizardKeys.lookupLoadFailed,
          onChanged: (value) =>
              wizard.selectProductType(value?.id, value?.name),
        ),
        LookupSinglePickerField(
          spec: LookupFieldSpecs.brand.copyWith(
            labelKey: ProductWizardKeys.brand,
            quickAddLabelKey: ProductWizardKeys.addNew,
          ),
          cubit: brands,
          selectedId: state.brandId,
          selectedName: state.brandName,
          enabled: !state.isBusy,
          loadErrorFallbackKey: ProductWizardKeys.lookupLoadFailed,
          onChanged: (value) => wizard.selectBrand(value?.id, value?.name),
        ),
      ),
      SizedBox(height: context.ui.spacing.md),
      _fieldPair(
        context,
        LookupSinglePickerField(
          spec: LookupFieldSpecs.country.copyWith(
            labelKey: ProductWizardKeys.originCountry,
            quickAddLabelKey: ProductWizardKeys.addNew,
          ),
          cubit: countries,
          selectedId: state.originCountryId,
          selectedName: state.originCountryName,
          enabled: !state.isBusy,
          loadErrorFallbackKey: ProductWizardKeys.lookupLoadFailed,
          onChanged: (value) =>
              wizard.selectOriginCountry(value?.id, value?.name),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                enabled: !state.isBusy,
                controller: modelCodeController,
                labelKey: ProductWizardKeys.modelCode,
                textDirection: TextDirection.ltr,
                inputFormatters: [LengthLimitingTextInputFormatter(100)],
                onChanged: wizard.updateModelCode,
              ),
            ),
            SizedBox(width: context.ui.spacing.sm),
            AppButton(
              ProductWizardKeys.generateModelCode,
              variant: AppButtonVariant.outlined,
              size: AppButtonSize.small,
              isLoading: state.generatingModelCode,
              onPressed: state.isBusy || state.generatingModelCode
                  ? null
                  : wizard.generateModelCode,
            ),
          ],
        ),
      ),
      SizedBox(height: context.ui.spacing.xs),
      AppText(
        ProductBasicKeys.modelCodeGenerateHint,
        type: AppTextType.bodySmall,
        color: context.ui.theme.colors.onSurfaceVariant,
      ),
      SizedBox(height: context.ui.spacing.md),
      AppText(ProductWizardKeys.authenticity, type: AppTextType.labelMedium),
      SizedBox(height: context.ui.spacing.xs),
      AppChipSelect<String>(
        multiple: false,
        enabled: !state.isBusy,
        selected: {state.authenticityStatus},
        options: [
          AppChipOption(
            value: 'original',
            label: ProductWizardKeys.original.tr(context: context),
          ),
          AppChipOption(
            value: 'non_original',
            label: ProductWizardKeys.nonOriginal.tr(context: context),
          ),
          AppChipOption(
            value: 'unknown',
            label: ProductWizardKeys.unknown.tr(context: context),
          ),
        ],
        onChanged: (values) {
          if (values.isNotEmpty) wizard.updateAuthenticityStatus(values.first);
        },
      ),
      SizedBox(height: context.ui.spacing.md),
      AppTextField(
        enabled: !state.isBusy,
        controller: descriptionController,
        labelKey: ProductWizardKeys.description,
        maxLines: 3,
        onChanged: wizard.updateDescription,
      ),
    ],
  );
}
