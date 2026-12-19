import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_categories_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/product_details_quick_add.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';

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
                quickAdd: ProductDetailsQuickAdd.quickAdd(
                  label: ProductBasicKeys.quickAddCategoryLabel.tr(
                    context: context,
                  ),
                  kind: CatalogLookupKind.categories,
                  cubit: _categories,
                ),
                onPrimaryChanged: _sections.categories.setPrimaryCategory,
              ),
              SizedBox(height: context.ui.spacing.lg),
              AppText(
                ProductBasicKeys.gendersLabel,
                type: AppTextType.titleSmall,
              ),
              SizedBox(height: context.ui.spacing.xs),
              LookupPickerField(
                spec: LookupFieldSpecs.gender,
                value: state.genderIds.toList(),
                fallbackNames: {
                  for (final gender in state.genders) gender.id: gender.name,
                },
                readOnly: widget.scope.readOnly,
                onChanged: (values) =>
                    _sections.categories.setGenders(values.toSet()),
                cubit: _genders,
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
