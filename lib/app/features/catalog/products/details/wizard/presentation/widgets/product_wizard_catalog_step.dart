import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_lookup_picker/app_lookup_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/pickers.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/widgets/product_wizard_basics_step.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class ProductWizardCatalogStep extends StatelessWidget {
  const ProductWizardCatalogStep({
    super.key,
    required this.state,
    required this.wizard,
    required this.categories,
    required this.genders,
    required this.addAction,
  });

  final ProductWizardState state;
  final ProductWizardCubit wizard;
  final LookupPickerCubit categories;
  final LookupPickerCubit genders;
  final WizardAddActionBuilder addAction;

  Map<int, String> _categoryPaths(
    List<CatalogLookup> options,
    List<CatalogLookup> selected,
  ) {
    final byId = <int, CatalogLookup>{
      for (final item in options) item.id: item,
      for (final item in selected) item.id: item,
    };
    return {
      for (final item in byId.values)
        item.id: byId[item.parentId]?.name == null
            ? item.name
            : '${byId[item.parentId]!.name} › ${item.name}',
    };
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(ProductWizardKeys.catalogStep, type: AppTextType.titleMedium),
      SizedBox(height: context.ui.spacing.md),
      AppText(ProductWizardKeys.categories, type: AppTextType.titleSmall),
      SizedBox(height: context.ui.spacing.xs),
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: categories,
        builder: (context, lookupState) {
          if (lookupState.status == LookupPickerStatus.loading &&
              lookupState.items.isEmpty) {
            return const AppSkeleton.tableRow(columns: 3);
          }
          final selectedItems = state.categoryNames.entries
              .map((entry) => CatalogLookup(id: entry.key, name: entry.value))
              .toList(growable: false);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lookupState.status == LookupPickerStatus.error)
                InlineBanner(
                  messageKey:
                      lookupState.failure?.messageKey ?? PickersKeys.loadFailed,
                  variant: InlineBannerVariant.error,
                ),
              if (lookupState.status == LookupPickerStatus.error)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    PickersKeys.retry,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    onPressed: state.isBusy ? null : categories.load,
                  ),
                ),
              CategorySelectionPicker(
                options: lookupState.items,
                selectedIds: state.categoryIds,
                selectedItems: selectedItems,
                categoryPaths: _categoryPaths(lookupState.items, selectedItems),
                primaryId: state.primaryCategoryId,
                onPrimaryChanged: wizard.setPrimaryCategory,
                onChanged: (ids) {
                  final names = <int, String>{
                    ...state.categoryNames,
                    for (final item in lookupState.items)
                      if (ids.contains(item.id)) item.id: item.name,
                  }..removeWhere((id, _) => !ids.contains(id));
                  wizard.setCategories(ids, names, state.primaryCategoryId);
                },
                onQueryChanged: categories.searchImmediately,
                enabled: !state.isBusy,
                addAction: addAction(CatalogLookupKind.categories, categories, (
                  value,
                ) {
                  if (value == null) return;
                  final ids = {...state.categoryIds, value.id};
                  final names = {...state.categoryNames, value.id: value.name};
                  wizard.setCategories(ids, names, state.primaryCategoryId);
                })?.call(context),
              ),
            ],
          );
        },
      ),
      SizedBox(height: context.ui.spacing.lg),
      AppText(ProductWizardKeys.genders, type: AppTextType.titleSmall),
      SizedBox(height: context.ui.spacing.xs),
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: genders,
        builder: (context, lookupState) {
          if (lookupState.status == LookupPickerStatus.loading &&
              lookupState.items.isEmpty) {
            return const AppSkeleton.tableRow(columns: 3);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lookupState.status == LookupPickerStatus.error)
                InlineBanner(
                  messageKey:
                      lookupState.failure?.messageKey ?? PickersKeys.loadFailed,
                  variant: InlineBannerVariant.error,
                ),
              if (lookupState.status == LookupPickerStatus.error)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    PickersKeys.retry,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    onPressed: state.isBusy ? null : genders.load,
                  ),
                ),
              AppLookupPicker<CatalogLookup>(
                options: lookupState.items,
                selectedValues: lookupState.items
                    .where((item) => state.genderIds.contains(item.id))
                    .toSet(),
                labelKey: PickersKeys.search,
                optionLabel: (item) => item.name,
                optionSubtitle: (item) => item.code,
                mode: AppLookupSelectionMode.multiple,
                onMultiChanged: (items) =>
                    wizard.setGenders(items.map((item) => item.id).toSet()),
                onQueryChanged: genders.searchImmediately,
                filterLocally: false,
                loading:
                    lookupState.status == LookupPickerStatus.loading ||
                    lookupState.status == LookupPickerStatus.loadingMore,
                errorKey: lookupState.status == LookupPickerStatus.error
                    ? PickersKeys.loadFailed
                    : null,
                enabled: !state.isBusy,
                onAddNew: addAction(CatalogLookupKind.genders, genders, (
                  value,
                ) {
                  if (value != null) {
                    wizard.setGenders({...state.genderIds, value.id});
                  }
                }),
              ),
            ],
          );
        },
      ),
      SizedBox(height: context.ui.spacing.md),
      AppText(ProductWizardKeys.sizingHint, type: AppTextType.bodySmall),
    ],
  );
}
