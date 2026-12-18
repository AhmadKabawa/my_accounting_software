import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/suggest_product_model_code_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class BasicSections {
  const BasicSections._({
    required this.scope,
    required this.header,
    required this.categories,
  });

  final ProductDetailsScope scope;
  final ProductHeaderSection header;
  final ProductCategoriesSection categories;

  static BasicSections ensure(ProductDetailsScope scope) {
    final productId = scope.productId;
    if (productId == null) {
      throw StateError('Basic product sections require a persisted product');
    }

    final header =
        scope.ensure(
              ProductSectionKey.header,
              () => ProductHeaderSection(
                loader: sl<BasicSectionsLoader>(param1: productId),
                scope: scope,
                suggestModelCode:
                    sl.isRegistered<SuggestProductModelCodeUseCase>()
                    ? sl<SuggestProductModelCodeUseCase>()
                    : null,
                flashMessages: sl.isRegistered<FlashMessages>()
                    ? sl<FlashMessages>()
                    : null,
              ),
            )
            as ProductHeaderSection;
    final categories =
        scope.ensure(
              ProductSectionKey.categories,
              () => ProductCategoriesSection(loader: header.loader),
            )
            as ProductCategoriesSection;
    final sections = BasicSections._(
      scope: scope,
      header: header,
      categories: categories,
    );
    header.onChanged = () {
      sections.publish();
      scope.onDraftChanged?.call();
    };
    categories.onChanged = () {
      sections.publish();
      scope.onDraftChanged?.call();
    };
    sections.publish();
    return sections;
  }

  void publish() {
    final identity = header.state;
    if (identity.loading || identity.failure != null) return;
    final placement = categories.state;
    scope.previewHub?.publish(
      IdentityPreviewSlice({
        'name': identity.name,
        'model_code': identity.modelCode,
        'description': identity.description,
        'product_type_id': identity.productTypeId > 0
            ? identity.productTypeId
            : null,
        'product_type_name': identity.productTypeName,
        'brand_name': identity.brandName,
        'gender_ids': placement.genderIds.toList(growable: false),
        'category_ids': placement.categoryIds.toList(growable: false),
        'primary_category_id': placement.primaryCategoryId,
      }),
    );
    scope.previewHub?.publish(
      PlacementPreviewSlice(
        categoryName: placement.primaryCategoryId == null
            ? null
            : placement.categoryNames[placement.primaryCategoryId],
      ),
    );
    final basicMissing = identity.name.trim().isEmpty ? 1 : 0;
    final placementMissing = identity.productTypeId > 0 ? 0 : 1;
    scope.previewHub?.publish(
      StepStatusSlice(1, basicMissing == 0, basicMissing),
    );
    scope.previewHub?.publish(
      StepStatusSlice(2, placementMissing == 0, placementMissing),
    );
  }
}
