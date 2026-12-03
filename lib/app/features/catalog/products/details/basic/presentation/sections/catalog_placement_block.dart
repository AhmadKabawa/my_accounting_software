import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/di/pickers_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/pickers.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class CatalogPlacementBlock extends StatefulWidget {
  const CatalogPlacementBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  State<CatalogPlacementBlock> createState() => _CatalogPlacementBlockState();
}

class _CatalogPlacementBlockState extends State<CatalogPlacementBlock> {
  late final BasicSections _sections = BasicSections.ensure(widget.scope);
  late final LookupPickerCubit _categories = _picker(CatalogLookupKind.categories);
  late final LookupPickerCubit _genders = _picker(CatalogLookupKind.genders);

  LookupPickerCubit _picker(CatalogLookupKind kind) =>
      sl<LookupPickerCubit>(param1: CatalogLookupPickerParams(kind));

  @override
  void initState() {
    super.initState();
    _categories.load();
    _genders.load();
  }

  Map<int, String> _paths(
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
  Widget build(BuildContext context) =>
      BlocBuilder<ProductCategoriesSection, ProductCategoriesState>(
        bloc: _sections.categories,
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
                  onPressed: _sections.categories.reload,
                ),
              ],
            );
          }
          final selected = state.categoryNames.entries
              .map((entry) => CatalogLookup(id: entry.key, name: entry.value))
              .toList(growable: false);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText(ProductBasicKeys.categoriesLabel, type: AppTextType.titleSmall),
              SizedBox(height: context.ui.spacing.xs),
              BlocBuilder<LookupPickerCubit, LookupPickerState>(
                bloc: _categories,
                builder: (context, lookupState) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (lookupState.status == LookupPickerStatus.error)
                      InlineBanner(
                        messageKey: lookupState.failure?.messageKey ?? PickersKeys.loadFailed,
                        variant: InlineBannerVariant.error,
                      ),
                    CategorySelectionPicker(
                      options: lookupState.items,
                      selectedIds: state.categoryIds,
                      selectedItems: selected,
                      categoryPaths: _paths(lookupState.items, selected),
                      primaryId: state.primaryCategoryId,
                      onPrimaryChanged: _sections.categories.setPrimaryCategory,
                      onChanged: (ids) {
                        final names = <int, String>{
                          ...state.categoryNames,
                          for (final item in lookupState.items)
                            if (ids.contains(item.id)) item.id: item.name,
                        }..removeWhere((id, _) => !ids.contains(id));
                        _sections.categories.setCategories(
                          ids,
                          names,
                          state.primaryCategoryId,
                        );
                      },
                      onQueryChanged: _categories.searchImmediately,
                      enabled: !widget.scope.readOnly,
                    ),
                    if (lookupState.status == LookupPickerStatus.error)
                      AppButton(
                        PickersKeys.retry,
                        variant: AppButtonVariant.text,
                        onPressed: widget.scope.readOnly ? null : _categories.load,
                      ),
                  ],
                ),
              ),
              SizedBox(height: context.ui.spacing.lg),
              AppText(ProductBasicKeys.gendersLabel, type: AppTextType.titleSmall),
              SizedBox(height: context.ui.spacing.xs),
              BlocBuilder<LookupPickerCubit, LookupPickerState>(
                bloc: _genders,
                builder: (context, lookupState) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (lookupState.status == LookupPickerStatus.error)
                      InlineBanner(
                        messageKey: lookupState.failure?.messageKey ?? PickersKeys.loadFailed,
                        variant: InlineBannerVariant.error,
                      ),
                    LookupMultiPicker(
                      options: lookupState.items,
                      selectedIds: state.genderIds,
                      onChanged: _sections.categories.setGenders,
                      enabled: !widget.scope.readOnly,
                    ),
                    if (lookupState.status == LookupPickerStatus.error)
                      AppButton(
                        PickersKeys.retry,
                        variant: AppButtonVariant.text,
                        onPressed: widget.scope.readOnly ? null : _genders.load,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      );

  @override
  void dispose() {
    _categories.close();
    _genders.close();
    super.dispose();
  }
}
