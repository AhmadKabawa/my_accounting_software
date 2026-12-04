import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_lookup_picker/app_lookup_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/pickers.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

typedef WizardAddActionBuilder =
    WidgetBuilder? Function(
      CatalogLookupKind kind,
      LookupPickerCubit cubit,
      ValueChanged<CatalogLookup?> onSelected,
    );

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
    required this.addAction,
  });

  final ProductWizardState state;
  final ProductWizardCubit wizard;
  final TextEditingController nameController;
  final TextEditingController modelCodeController;
  final TextEditingController descriptionController;
  final LookupPickerCubit types;
  final LookupPickerCubit brands;
  final LookupPickerCubit countries;
  final WizardAddActionBuilder addAction;

  CatalogLookup? _selected(List<CatalogLookup> items, int? id, String? name) {
    if (id == null) return null;
    for (final item in items) {
      if (item.id == id) return item;
    }
    return name == null ? null : CatalogLookup(id: id, name: name);
  }

  Widget _singlePicker({
    required BuildContext context,
    required AppKey labelKey,
    required LookupPickerCubit cubit,
    required int? selectedId,
    required String? selectedName,
    required ValueChanged<CatalogLookup?> onChanged,
    WidgetBuilder? onAddNew,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(labelKey, type: AppTextType.labelMedium),
      SizedBox(height: context.ui.spacing.xs),
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: cubit,
        builder: (context, pickerState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (pickerState.status == LookupPickerStatus.error)
              InlineBanner(
                messageKey:
                    pickerState.failure?.messageKey ?? PickersKeys.loadFailed,
                variant: InlineBannerVariant.error,
              ),
            AppLookupPicker<CatalogLookup>(
              options: pickerState.items,
              labelKey: PickersKeys.search,
              optionLabel: (item) => item.name,
              optionSubtitle: (item) => item.code,
              mode: AppLookupSelectionMode.single,
              value: _selected(pickerState.items, selectedId, selectedName),
              loading:
                  pickerState.status == LookupPickerStatus.loading ||
                  pickerState.status == LookupPickerStatus.loadingMore,
              enabled: !state.isBusy,
              errorKey: pickerState.status == LookupPickerStatus.error
                  ? PickersKeys.loadFailed
                  : null,
              filterLocally: false,
              onChanged: onChanged,
              onQueryChanged: cubit.searchImmediately,
              onAddNew: onAddNew,
            ),
            if (pickerState.status == LookupPickerStatus.error)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  PickersKeys.retry,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.text,
                  onPressed: state.isBusy ? null : cubit.load,
                ),
              ),
          ],
        ),
      ),
    ],
  );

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
        _singlePicker(
          context: context,
          labelKey: ProductWizardKeys.productType,
          cubit: types,
          selectedId: state.productTypeId,
          selectedName: state.productTypeName,
          onChanged: (value) =>
              wizard.selectProductType(value?.id, value?.name),
          onAddNew: addAction(
            CatalogLookupKind.productTypes,
            types,
            (value) => wizard.selectProductType(value?.id, value?.name),
          ),
        ),
        _singlePicker(
          context: context,
          labelKey: ProductWizardKeys.brand,
          cubit: brands,
          selectedId: state.brandId,
          selectedName: state.brandName,
          onChanged: (value) => wizard.selectBrand(value?.id, value?.name),
          onAddNew: addAction(
            CatalogLookupKind.brands,
            brands,
            (value) => wizard.selectBrand(value?.id, value?.name),
          ),
        ),
      ),
      SizedBox(height: context.ui.spacing.md),
      _fieldPair(
        context,
        _singlePicker(
          context: context,
          labelKey: ProductWizardKeys.originCountry,
          cubit: countries,
          selectedId: state.originCountryId,
          selectedName: state.originCountryName,
          onChanged: (value) =>
              wizard.selectOriginCountry(value?.id, value?.name),
          onAddNew: addAction(
            CatalogLookupKind.countries,
            countries,
            (value) => wizard.selectOriginCountry(value?.id, value?.name),
          ),
        ),
        AppTextField(
          enabled: !state.isBusy,
          controller: modelCodeController,
          labelKey: ProductWizardKeys.modelCode,
          textDirection: TextDirection.ltr,
          inputFormatters: [LengthLimitingTextInputFormatter(100)],
          onChanged: wizard.updateModelCode,
        ),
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
