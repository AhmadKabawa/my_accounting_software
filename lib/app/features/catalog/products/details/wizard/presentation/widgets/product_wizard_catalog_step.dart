import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_lookup_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/localization/pickers_keys.dart';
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
          final categoryOptions = <int, CatalogLookup>{
            for (final item in lookupState.items) item.id: item,
            for (final entry in state.categoryNames.entries)
              if (!lookupState.items.any((item) => item.id == entry.key))
                entry.key: CatalogLookup(id: entry.key, name: entry.value),
          };
          final paths = _categoryPaths(
            lookupState.items,
            categoryOptions.values.toList(growable: false),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppEntityPicker<int>(
                options: [
                  for (final item in categoryOptions.values)
                    AppEntityOption<int>(
                      value: item.id,
                      label: paths[item.id] ?? item.name,
                      code: item.code,
                    ),
                ],
                selectionMode: AppEntitySelectionMode.multi,
                selected: state.categoryIds.toList(growable: false),
                label: ProductWizardKeys.categories.tr(context: context),
                enabled: !state.isBusy,
                clearable: true,
                isLoading:
                    lookupState.status == LookupPickerStatus.loading ||
                    lookupState.status == LookupPickerStatus.loadingMore,
                loadError: lookupState.status == LookupPickerStatus.error
                    ? (lookupState.failure?.messageKey ??
                              PickersKeys.loadFailed)
                          .tr(context: context)
                    : null,
                onRetry: state.isBusy ? null : categories.retry,
                hasMore: lookupState.hasMore,
                onLoadMore: categories.loadMore,
                onSearchChanged: categories.searchImmediately,
                filters: lookupState.hasMore
                    ? null
                    : [
                        AppEntityFilter<int>(
                          id: 'category_level',
                          label: ProductLookupKeys.categoryHierarchyFilter.tr(
                            context: context,
                          ),
                          values: [
                            AppEntityFilterValue<int>(
                              id: 'top_level',
                              label: ProductLookupKeys.categoryTopLevel.tr(
                                context: context,
                              ),
                              matches: (option) =>
                                  categoryOptions[option.value]?.parentId ==
                                  null,
                            ),
                            AppEntityFilterValue<int>(
                              id: 'subcategory',
                              label: ProductLookupKeys.categorySubcategory.tr(
                                context: context,
                              ),
                              matches: (option) =>
                                  categoryOptions[option.value]?.parentId !=
                                  null,
                            ),
                          ],
                        ),
                      ],
                sorts: lookupState.hasMore
                    ? null
                    : [
                        AppEntitySort<int>(
                          id: 'category_name',
                          label: ProductLookupKeys.categorySortName.tr(
                            context: context,
                          ),
                          compare: (a, b) => a.label
                              .split(' › ')
                              .last
                              .toLowerCase()
                              .compareTo(
                                b.label.split(' › ').last.toLowerCase(),
                              ),
                        ),
                        AppEntitySort<int>(
                          id: 'category_path',
                          label: ProductLookupKeys.categorySortPath.tr(
                            context: context,
                          ),
                          compare: (a, b) => a.label.toLowerCase().compareTo(
                            b.label.toLowerCase(),
                          ),
                        ),
                      ],
                onChanged: (values) {
                  final ids = values.toSet();
                  final names = <int, String>{
                    for (final id in ids)
                      id:
                          categoryOptions[id]?.name ??
                          state.categoryNames[id] ??
                          '',
                  };
                  final primary =
                      state.primaryCategoryId != null &&
                          ids.contains(state.primaryCategoryId)
                      ? state.primaryCategoryId
                      : (ids.isEmpty ? null : ids.first);
                  wizard.setCategories(ids, names, primary);
                },
              ),
              if (addAction(CatalogLookupKind.categories, categories, (value) {
                    if (value == null) return;
                    final ids = {...state.categoryIds, value.id};
                    wizard.setCategories(ids, {
                      ...state.categoryNames,
                      value.id: value.name,
                    }, state.primaryCategoryId ?? value.id);
                  })
                  case final action?)
                action(context),
              if (lookupState.status == LookupPickerStatus.error)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    PickersKeys.retry,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    onPressed: state.isBusy ? null : categories.retry,
                  ),
                ),
              SizedBox(height: context.ui.spacing.sm),
              AppEntityPicker<int>(
                options: [
                  for (final id in state.categoryIds)
                    AppEntityOption<int>(
                      value: id,
                      label: paths[id] ?? state.categoryNames[id] ?? '$id',
                    ),
                ],
                selectionMode: AppEntitySelectionMode.single,
                selected: state.primaryCategoryId == null
                    ? const []
                    : [state.primaryCategoryId!],
                label: ProductWizardKeys.categories.tr(context: context),
                enabled: !state.isBusy && state.categoryIds.isNotEmpty,
                clearable: false,
                onChanged: (values) => wizard.setPrimaryCategory(
                  values.isEmpty ? null : values.first,
                ),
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
          final genderOptions = <int, CatalogLookup>{
            for (final item in lookupState.items) item.id: item,
          };
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppEntityPicker<int>(
                options: [
                  for (final item in genderOptions.values)
                    AppEntityOption<int>(
                      value: item.id,
                      label: item.name,
                      code: item.code,
                    ),
                  for (final id in state.genderIds)
                    if (!genderOptions.containsKey(id))
                      AppEntityOption<int>(value: id, label: '$id'),
                ],
                selectionMode: AppEntitySelectionMode.multi,
                selected: state.genderIds.toList(growable: false),
                label: ProductWizardKeys.genders.tr(context: context),
                enabled: !state.isBusy,
                clearable: true,
                isLoading:
                    lookupState.status == LookupPickerStatus.loading ||
                    lookupState.status == LookupPickerStatus.loadingMore,
                loadError: lookupState.status == LookupPickerStatus.error
                    ? (lookupState.failure?.messageKey ??
                              PickersKeys.loadFailed)
                          .tr(context: context)
                    : null,
                onRetry: state.isBusy ? null : genders.retry,
                hasMore: lookupState.hasMore,
                onLoadMore: genders.loadMore,
                onSearchChanged: genders.searchImmediately,
                onChanged: (values) => wizard.setGenders(values.toSet()),
              ),
              if (addAction(CatalogLookupKind.genders, genders, (value) {
                    if (value != null) {
                      wizard.setGenders({...state.genderIds, value.id});
                    }
                  })
                  case final action?)
                action(context),
            ],
          );
        },
      ),
      SizedBox(height: context.ui.spacing.md),
      AppText(ProductWizardKeys.sizingHint, type: AppTextType.bodySmall),
    ],
  );
}
