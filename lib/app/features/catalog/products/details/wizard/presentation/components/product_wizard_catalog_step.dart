import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/local_lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

typedef WizardQuickAddBuilder =
    AppEntityQuickAdd<int>? Function(
      CatalogLookupKind kind,
      LookupPickerCubit cubit,
    );

class ProductWizardCatalogStep extends StatelessWidget {
  const ProductWizardCatalogStep({
    super.key,
    required this.state,
    required this.wizard,
    required this.categories,
    required this.genders,
    required this.quickAdd,
  });

  final ProductWizardState state;
  final ProductWizardCubit wizard;
  final LookupPickerCubit categories;
  final LookupPickerCubit genders;
  final WizardQuickAddBuilder quickAdd;

  String _categoryPath(CatalogLookup item, Map<int, CatalogLookup> options) {
    final path = <String>[item.name];
    final visited = <int>{item.id};
    var parentId = item.parentId;
    while (parentId != null && visited.add(parentId)) {
      final parent = options[parentId];
      if (parent == null) break;
      path.insert(0, parent.name);
      parentId = parent.parentId;
    }
    return path.join(' › ');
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
            ...lookupState.known,
            for (final item in lookupState.items) item.id: item,
            for (final entry in state.categoryNames.entries)
              if (!lookupState.known.containsKey(entry.key) &&
                  !lookupState.items.any((item) => item.id == entry.key))
                entry.key: CatalogLookup(id: entry.key, name: entry.value),
          };
          final selectedCategoryOptions = [
            for (final id in state.categoryIds)
              if (categoryOptions[id] case final item?)
                CatalogLookup(
                  id: item.id,
                  name: _categoryPath(item, categoryOptions),
                  code: item.code,
                  parentId: item.parentId,
                )
              else
                CatalogLookup(id: id, name: state.categoryNames[id] ?? ''),
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LookupPickerField(
                spec: LookupFieldSpecs.category.copyWith(
                  optionBuilder: (item) {
                    return AppEntityOption<int>(
                      value: item.id,
                      label: _categoryPath(item, categoryOptions),
                      code: item.code,
                      data: {'parentId': item.parentId},
                    );
                  },
                ),
                quickAdd: quickAdd(CatalogLookupKind.categories, categories),
                cubit: categories,
                value: state.categoryIds.toList(growable: false),
                readOnly: state.isBusy,
                enabled: !state.isBusy,
                fallbackNames: state.categoryNames,
                onChanged: (values) {
                  final ids = values.toSet();
                  final names = <int, String>{
                    for (final id in ids)
                      id:
                          categoryOptions[id]?.name ??
                          state.categoryNames[id] ??
                          '',
                  };
                  final primary = ids.isEmpty
                      ? null
                      : state.primaryCategoryId != null &&
                            ids.contains(state.primaryCategoryId)
                      ? state.primaryCategoryId
                      : ids.length == 1
                      ? ids.first
                      : null;
                  wizard.setCategories(ids, names, primary);
                },
              ),
              if (lookupState.status == LookupPickerStatus.error)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    ProductWizardKeys.lookupRetry,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.text,
                    onPressed: state.isBusy ? null : categories.retry,
                  ),
                ),
              SizedBox(height: context.ui.spacing.sm),
              LocalLookupPickerField(
                spec: LookupFieldSpecs.category.copyWith(
                  labelKey: ProductBasicKeys.primaryCategoryLabel,
                  selectionMode: LookupFieldSelectionMode.single,
                  clearable: false,
                  quickAddLabelKey: null,
                  clearQuickAddLabelKey: true,
                ),
                items: selectedCategoryOptions,
                value: state.primaryCategoryId == null
                    ? const []
                    : [state.primaryCategoryId!],
                fallbackNames: {
                  for (final item in selectedCategoryOptions)
                    item.id: item.name,
                },
                fallbackItems: {
                  for (final item in selectedCategoryOptions)
                    item.id: item,
                },
                readOnly: state.isBusy,
                enabled: !state.isBusy && state.categoryIds.isNotEmpty,
                onChanged: (ids) =>
                    wizard.setPrimaryCategory(ids.isEmpty ? null : ids.first),
              ),
              if (state.categoryIds.isNotEmpty &&
                  state.primaryCategoryId == null)
                InlineBanner(
                  messageKey: ProductBasicKeys.primaryCategoryRequired,
                  variant: InlineBannerVariant.error,
                ),
            ],
          );
        },
      ),
      SizedBox(height: context.ui.spacing.lg),
      AppText(ProductWizardKeys.genders, type: AppTextType.titleSmall),
      SizedBox(height: context.ui.spacing.xs),
      LookupPickerField(
        spec: LookupFieldSpecs.gender.copyWith(
          labelKey: ProductWizardKeys.genders,
          quickAddLabelKey: ProductWizardKeys.addNew,
        ),
        value: state.genderIds.toList(),
        readOnly: false,
        enabled: !state.isBusy,
        loadErrorFallbackKey: ProductWizardKeys.lookupLoadFailed,
        quickAdd: quickAdd(CatalogLookupKind.genders, genders),
        onChanged: (values) => wizard.setGenders(values.toSet()),
        cubit: genders,
      ),
      SizedBox(height: context.ui.spacing.md),
      AppText(ProductWizardKeys.sizingHint, type: AppTextType.bodySmall),
    ],
  );
}
