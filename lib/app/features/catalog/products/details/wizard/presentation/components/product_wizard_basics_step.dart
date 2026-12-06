import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_specs.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_quick_create_dialog/app_quick_create_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create/product_quick_create_key_resolver.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

typedef WizardQuickAddBuilder =
    AppEntityQuickAdd<int>? Function(
      CatalogLookupKind kind,
      LookupPickerCubit cubit,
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
    required this.quickAdd,
    required this.canQuickAdd,
  });

  final ProductWizardState state;
  final ProductWizardCubit wizard;
  final TextEditingController nameController;
  final TextEditingController modelCodeController;
  final TextEditingController descriptionController;
  final LookupPickerCubit types;
  final LookupPickerCubit brands;
  final LookupPickerCubit countries;
  final WizardQuickAddBuilder quickAdd;
  final bool canQuickAdd;

  Widget _singlePicker({
    required BuildContext context,
    required AppKey labelKey,
    required LookupPickerCubit cubit,
    required int? selectedId,
    required String? selectedName,
    required ValueChanged<CatalogLookup?> onChanged,
    AppEntityQuickAdd<int>? launcherQuickAdd,
    QuickCreateSpec? quickCreateSpec,
  }) => BlocBuilder<LookupPickerCubit, LookupPickerState>(
    bloc: cubit,
    builder: (context, pickerState) {
      final options = <int, CatalogLookup>{
        for (final item in pickerState.items) item.id: item,
        if (selectedId != null &&
            !pickerState.items.any((item) => item.id == selectedId))
          selectedId: CatalogLookup(id: selectedId, name: selectedName ?? ''),
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppEntityPicker<int>(
            options: [
              for (final item in options.values)
                AppEntityOption<int>(
                  value: item.id,
                  label: item.name,
                  code: item.code,
                ),
            ],
            selectionMode: AppEntitySelectionMode.single,
            selected: selectedId == null ? const [] : [selectedId],
            label: labelKey.tr(context: context),
            enabled: !state.isBusy,
            clearable: true,
            isLoading:
                pickerState.status == LookupPickerStatus.loading ||
                pickerState.status == LookupPickerStatus.loadingMore,
            loadError: pickerState.status == LookupPickerStatus.error
                ? (pickerState.failure?.messageKey ??
                          ProductWizardKeys.lookupLoadFailed)
                      .tr(context: context)
                : null,
            onRetry: state.isBusy ? null : cubit.retry,
            hasMore: pickerState.hasMore,
            onLoadMore: cubit.loadMore,
            onSearchChanged: cubit.searchImmediately,
            filters: pickerState.hasMore
                ? null
                : [
                    AppEntityFilter<int>(
                      id: 'lookup_code',
                      label: ProductWizardKeys.lookupCodeFilter.tr(
                        context: context,
                      ),
                      values: [
                        AppEntityFilterValue<int>(
                          id: 'with_code',
                          label: ProductWizardKeys.lookupHasCode.tr(
                            context: context,
                          ),
                          matches: (option) =>
                              option.code?.trim().isNotEmpty ?? false,
                        ),
                        AppEntityFilterValue<int>(
                          id: 'without_code',
                          label: ProductWizardKeys.lookupWithoutCode.tr(
                            context: context,
                          ),
                          matches: (option) =>
                              option.code?.trim().isNotEmpty != true,
                        ),
                      ],
                    ),
                  ],
            sorts: pickerState.hasMore
                ? null
                : [
                    AppEntitySort<int>(
                      id: 'lookup_name',
                      label: ProductWizardKeys.lookupSortName.tr(
                        context: context,
                      ),
                      compare: (a, b) => a.label.toLowerCase().compareTo(
                        b.label.toLowerCase(),
                      ),
                    ),
                    AppEntitySort<int>(
                      id: 'lookup_code',
                      label: ProductWizardKeys.lookupSortCode.tr(
                        context: context,
                      ),
                      compare: (a, b) => (a.code ?? '').toLowerCase().compareTo(
                        (b.code ?? '').toLowerCase(),
                      ),
                    ),
                  ],
            canQuickAdd:
                launcherQuickAdd != null ||
                (canQuickAdd &&
                    quickCreateSpec != null &&
                    cubit.quickCreateContract != null),
            quickAdd:
                launcherQuickAdd ??
                (canQuickAdd &&
                        quickCreateSpec != null &&
                        cubit.quickCreateContract != null
                    ? AppEntityQuickAdd<int>(
                        label: ProductQuickCreateKeyResolver.nameLabel(
                          quickCreateSpec,
                        ).tr(context: context),
                        onAdd: (dialogContext, name) async {
                          final spec = quickCreateSpec;
                          final contract = cubit.quickCreateContract;
                          if (contract == null) return null;
                          final created = await AppQuickCreateDialog.show(
                            dialogContext,
                            initialName: name,
                            titleKey: ProductQuickCreateKeyResolver.title(spec),
                            nameLabelKey:
                                ProductQuickCreateKeyResolver.nameLabel(spec),
                            codeLabelKey:
                                ProductQuickCreateKeyResolver.codeLabel(spec),
                            onSave: contract.create,
                          );
                          if (created == null) return null;
                          final item = CatalogLookup(
                            id: created.id,
                            name: created.name,
                            code: created.code,
                          );
                          cubit.insertCreated(item);
                          return AppEntityOption<int>(
                            value: item.id,
                            label: item.name,
                            code: item.code,
                          );
                        },
                      )
                    : null),
            onChanged: (values) {
              if (values.isEmpty) {
                onChanged(null);
                return;
              }
              final id = values.first;
              CatalogLookup? selected;
              for (final item in cubit.state.items) {
                if (item.id == id) {
                  selected = item;
                  break;
                }
              }
              onChanged(
                selected ??
                    options[id] ??
                    CatalogLookup(id: id, name: selectedName ?? ''),
              );
            },
          ),
        ],
      );
    },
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
          quickCreateSpec: QuickCreateSpecs.productType,
        ),
        _singlePicker(
          context: context,
          labelKey: ProductWizardKeys.brand,
          cubit: brands,
          selectedId: state.brandId,
          selectedName: state.brandName,
          onChanged: (value) => wizard.selectBrand(value?.id, value?.name),
          quickCreateSpec: QuickCreateSpecs.brand,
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
          launcherQuickAdd: quickAdd(CatalogLookupKind.countries, countries),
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
