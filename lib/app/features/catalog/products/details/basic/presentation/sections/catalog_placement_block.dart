import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/basic_lookup_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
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
  late final BasicLookupCubit _categories = _picker(CatalogLookupKind.categories);
  late final BasicLookupCubit _genders = _picker(CatalogLookupKind.genders);

  BasicLookupCubit _picker(CatalogLookupKind kind) =>
      sl<BasicLookupCubit>(param1: BasicLookupParams(kind));

  @override
  void initState() {
    super.initState();
    _categories.load();
    _genders.load();
  }

  List<CatalogLookup> _pathOptions(
    List<CatalogLookup> options,
    Map<int, String> selectedNames,
  ) {
    final byId = <int, CatalogLookup>{
      for (final item in options) item.id: item,
      for (final entry in selectedNames.entries)
        if (!options.any((item) => item.id == entry.key))
          entry.key: CatalogLookup(id: entry.key, name: entry.value),
    };
    return [
      for (final item in byId.values)
        CatalogLookup(
          id: item.id,
          name: byId[item.parentId]?.name == null
              ? item.name
              : '${byId[item.parentId]!.name} › ${item.name}',
          parentId: item.parentId,
        ),
    ];
  }

  void _addCategory(CatalogLookup? item, ProductCategoriesState state) {
    if (item == null) return;
    final ids = {...state.categoryIds, item.id};
    final matches = _categories.state.items.where((option) => option.id == item.id);
    final categoryName = matches.isEmpty ? item.name.split(' › ').last : matches.first.name;
    final names = {...state.categoryNames, item.id: categoryName};
    _sections.categories.setCategories(ids, names, state.primaryCategoryId);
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
                  TemplateKeys.retry,
                  variant: AppButtonVariant.text,
                  onPressed: _sections.categories.reload,
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText(ProductBasicKeys.categoriesLabel, type: AppTextType.titleSmall),
              SizedBox(height: context.ui.spacing.xs),
              BlocBuilder<BasicLookupCubit, BasicLookupState>(
                bloc: _categories,
                builder: (context, lookupState) {
                  final options = _pathOptions(lookupState.items, state.categoryNames);
                  final selectedPrimary = options.where(
                    (item) => item.id == state.primaryCategoryId,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (lookupState.failure != null)
                        InlineBanner(
                          messageKey: lookupState.failure!.messageKey,
                          variant: InlineBannerVariant.error,
                        ),
                      SearchableDropdown<CatalogLookup>(
                        options: options,
                        labelKey: CatalogUiKeys.search,
                        optionLabel: (item) => item.name,
                        value: null,
                        onChanged: (item) => _addCategory(item, state),
                        onQueryChanged: _categories.search,
                        filterLocally: false,
                        loading: lookupState.status == BasicLookupStatus.loading,
                        errorKey: lookupState.failure?.messageKey,
                        emptyKey: CatalogUiKeys.noOptions,
                        enabled: !widget.scope.readOnly,
                      ),
                      SizedBox(height: context.ui.spacing.sm),
                      AppChipSelect<int>(
                        options: options
                            .map((item) => AppChipOption<int>(
                                  value: item.id,
                                  label: item.name,
                                ))
                            .toList(growable: false),
                        selected: state.categoryIds,
                        onChanged: (ids) {
                          final names = <int, String>{
                            ...state.categoryNames,
                            for (final item in _categories.state.items)
                              if (ids.contains(item.id)) item.id: item.name,
                          }..removeWhere((id, _) => !ids.contains(id));
                          _sections.categories.setCategories(
                            ids,
                            names,
                            state.primaryCategoryId,
                          );
                        },
                        searchable: true,
                        enabled: !widget.scope.readOnly,
                      ),
                      SizedBox(height: context.ui.spacing.sm),
                      SearchableDropdown<CatalogLookup>(
                        options: options,
                        labelKey: ProductBasicKeys.primaryCategoryLabel,
                        optionLabel: (item) => item.name,
                        value: selectedPrimary.isEmpty ? null : selectedPrimary.first,
                        onChanged: (item) => _sections.categories.setPrimaryCategory(item?.id),
                        onQueryChanged: _categories.search,
                        filterLocally: false,
                        loading: lookupState.status == BasicLookupStatus.loading,
                        emptyKey: CatalogUiKeys.noOptions,
                        enabled: !widget.scope.readOnly && state.categoryIds.isNotEmpty,
                        clearable: false,
                      ),
                      if (lookupState.status == BasicLookupStatus.error)
                        AppButton(
                          TemplateKeys.retry,
                          variant: AppButtonVariant.text,
                          onPressed: widget.scope.readOnly ? null : _categories.load,
                        ),
                    ],
                  );
                },
              ),
              SizedBox(height: context.ui.spacing.lg),
              AppText(ProductBasicKeys.gendersLabel, type: AppTextType.titleSmall),
              SizedBox(height: context.ui.spacing.xs),
              BlocBuilder<BasicLookupCubit, BasicLookupState>(
                bloc: _genders,
                builder: (context, lookupState) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (lookupState.failure != null)
                      InlineBanner(
                        messageKey: lookupState.failure!.messageKey,
                        variant: InlineBannerVariant.error,
                      ),
                    AppChipSelect<int>(
                      options: lookupState.items
                          .map((item) => AppChipOption<int>(
                                value: item.id,
                                label: item.name,
                              ))
                          .toList(growable: false),
                      selected: state.genderIds,
                      onChanged: _sections.categories.setGenders,
                      searchable: true,
                      enabled: !widget.scope.readOnly,
                    ),
                    if (lookupState.status == BasicLookupStatus.error)
                      AppButton(
                        TemplateKeys.retry,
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
