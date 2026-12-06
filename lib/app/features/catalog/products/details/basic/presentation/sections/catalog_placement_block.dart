import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_categories_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/core/localization/keys/quick_create_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/product_details_quick_add.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class CatalogPlacementBlock extends StatefulWidget {
  const CatalogPlacementBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  State<CatalogPlacementBlock> createState() => _CatalogPlacementBlockState();
}

class _CatalogPlacementBlockState extends State<CatalogPlacementBlock> {
  late final BasicSections _sections = BasicSections.ensure(widget.scope);
  late final LookupPickerCubit _categories = _picker(
    CatalogLookupKind.categories,
  );
  late final LookupPickerCubit _genders = _picker(CatalogLookupKind.genders);

  LookupPickerCubit _picker(CatalogLookupKind kind) =>
      sl<LookupPickerCubit>(param1: CatalogLookupPickerParams(kind));

  bool get _canManageMasterData =>
      !widget.scope.readOnly &&
      sl.isRegistered<AccessCubit>() &&
      sl<AccessCubit>().can(Permissions.masterData.manage);

  @override
  void initState() {
    super.initState();
    _categories.load();
    _genders.load();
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
              AppText(
                ProductBasicKeys.categoriesLabel,
                type: AppTextType.titleSmall,
              ),
              SizedBox(height: context.ui.spacing.xs),
              BasicCategoriesField(
                cubit: _categories,
                selectedIds: state.categoryIds,
                selectedNames: state.categoryNames,
                knownCategories: state.categories,
                primaryCategoryId: state.primaryCategoryId,
                readOnly: widget.scope.readOnly,
                onChanged: (ids, names) => _sections.categories.setCategories(
                  ids,
                  names,
                  state.primaryCategoryId,
                ),
                onAddNew: ProductDetailsQuickAdd.action(
                  labelKey: QuickCreateDialogKeys.title,
                  canManage: _canManageMasterData,
                  isBusy: false,
                  kind: CatalogLookupKind.categories,
                  cubit: _categories,
                  onSelected: (value) {
                    if (value == null) return;
                    final ids = {...state.categoryIds, value.id};
                    _sections.categories.setCategories(ids, {
                      ...state.categoryNames,
                      value.id: value.name,
                    }, state.primaryCategoryId ?? value.id);
                  },
                ),
                onPrimaryChanged: _sections.categories.setPrimaryCategory,
              ),
              SizedBox(height: context.ui.spacing.lg),
              AppText(
                ProductBasicKeys.gendersLabel,
                type: AppTextType.titleSmall,
              ),
              SizedBox(height: context.ui.spacing.xs),
              BlocBuilder<LookupPickerCubit, LookupPickerState>(
                bloc: _genders,
                builder: (context, lookupState) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppEntityPicker<int>(
                      options: [
                        for (final item in lookupState.items)
                          AppEntityOption<int>(
                            value: item.id,
                            label: item.name,
                            code: item.code,
                          ),
                        for (final item in state.genders)
                          if (!lookupState.items.any(
                            (loaded) => loaded.id == item.id,
                          ))
                            AppEntityOption<int>(
                              value: item.id,
                              label: item.name,
                              code: item.code,
                            ),
                        for (final id in state.genderIds)
                          if (!lookupState.items.any((item) => item.id == id) &&
                              !state.genders.any((item) => item.id == id))
                            AppEntityOption<int>(value: id, label: '$id'),
                      ],
                      selectionMode: AppEntitySelectionMode.multi,
                      selected: state.genderIds.toList(growable: false),
                      label: ProductBasicKeys.gendersLabel.tr(context: context),
                      enabled: !widget.scope.readOnly,
                      clearable: true,
                      isLoading:
                          lookupState.status == LookupPickerStatus.loading ||
                          lookupState.status == LookupPickerStatus.loadingMore,
                      loadError: lookupState.failure?.messageKey.tr(
                        context: context,
                      ),
                      onRetry: widget.scope.readOnly ? null : _genders.retry,
                      hasMore: lookupState.hasMore,
                      onLoadMore: _genders.loadMore,
                      onSearchChanged: widget.scope.readOnly
                          ? null
                          : _genders.searchImmediately,
                      filters: lookupState.hasMore
                          ? null
                          : [
                              AppEntityFilter<int>(
                                id: 'gender_code',
                                label: ProductBasicKeys.lookupCodeFilter.tr(
                                  context: context,
                                ),
                                values: [
                                  AppEntityFilterValue<int>(
                                    id: 'with_code',
                                    label: ProductBasicKeys.lookupHasCode.tr(
                                      context: context,
                                    ),
                                    matches: (option) =>
                                        option.code?.trim().isNotEmpty ?? false,
                                  ),
                                  AppEntityFilterValue<int>(
                                    id: 'without_code',
                                    label: ProductBasicKeys.lookupWithoutCode
                                        .tr(context: context),
                                    matches: (option) =>
                                        option.code?.trim().isNotEmpty != true,
                                  ),
                                ],
                              ),
                            ],
                      sorts: lookupState.hasMore
                          ? null
                          : [
                              AppEntitySort<int>(
                                id: 'gender_name',
                                label: ProductBasicKeys.lookupSortName.tr(
                                  context: context,
                                ),
                                compare: (a, b) => a.label
                                    .toLowerCase()
                                    .compareTo(b.label.toLowerCase()),
                              ),
                              AppEntitySort<int>(
                                id: 'gender_code',
                                label: ProductBasicKeys.lookupSortCode.tr(
                                  context: context,
                                ),
                                compare: (a, b) => (a.code ?? '')
                                    .toLowerCase()
                                    .compareTo((b.code ?? '').toLowerCase()),
                              ),
                            ],
                      onChanged: (values) =>
                          _sections.categories.setGenders(values.toSet()),
                    ),
                    if (ProductDetailsQuickAdd.action(
                          labelKey: QuickCreateDialogKeys.title,
                          canManage: _canManageMasterData,
                          isBusy: false,
                          kind: CatalogLookupKind.genders,
                          cubit: _genders,
                          onSelected: (value) {
                            if (value == null) return;
                            _sections.categories.setGenders({
                              ...state.genderIds,
                              value.id,
                            });
                          },
                        )
                        case final action?)
                      action(context),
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
