import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';
import 'package:accounting_software/app/core/foundation/validation/slug.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

abstract final class ProductHeaderMapper {
  static ProductHeaderState fromData(BasicSectionsData data) =>
      ProductHeaderState(
        loading: false,
        name: data.name,
        slug: data.slug,
        modelCode: data.modelCode,
        description: data.description,
        authenticityStatus: data.authenticityStatus,
        productTypeId: data.productTypeId,
        productTypeName: data.productTypeName,
        brandId: data.brandId,
        brandName: data.brandName,
        brandSlug: data.brandSlug,
        originCountryId: data.originCountryId,
        originCountryName: data.originCountryName,
        variantCount: data.variantCount,
        attributeValueCount: data.attributeValueCount,
        optionValueCount: data.optionValueCount,
      );

  static Map<String, String?> displayFromData(BasicSectionsData data) => {
    'productTypeName': data.productTypeName,
    'brandName': data.brandName,
    'brandSlug': data.brandSlug,
    'originCountryName': data.originCountryName,
  };

  static Map<String, Object?> payloadFromData(BasicSectionsData data) => {
    'name': data.name,
    'slug': data.slug,
    'product_type_id': data.productTypeId,
    'brand_id': data.brandId,
    'origin_country_id': data.originCountryId,
    'authenticity_status': data.authenticityStatus,
    'description': data.description,
    'model_code': data.modelCode,
  };
  static List<SectionIssue> validate(ProductHeaderState state) {
    if (state.name.trim().isEmpty) {
      return [
        SectionIssue(
          sectionKey: ProductSectionKey.header,
          fieldKey: 'name',
          messageKey: ProductBasicKeys.nameRequired,
        ),
      ];
    }
    if (!Slug.pattern.hasMatch(state.slug)) {
      return [
        SectionIssue(
          sectionKey: ProductSectionKey.header,
          fieldKey: 'slug',
          messageKey: ProductBasicKeys.slugInvalid,
        ),
      ];
    }
    if (state.description.length > 2000) {
      return [
        SectionIssue(
          sectionKey: ProductSectionKey.header,
          fieldKey: 'description',
          messageKey: ProductBasicKeys.descriptionTooLong,
        ),
      ];
    }
    return const [];
  }

  static ProductHeaderState restoreState(
    ProductHeaderState current,
    Map<String, Object?> baseline,
    Map<String, String?> display,
  ) => ProductHeaderState(
    loading: false,
    name: baseline['name'] as String? ?? '',
    slug: baseline['slug'] as String? ?? '',
    modelCode: baseline['model_code'] as String? ?? '',
    description: baseline['description'] as String? ?? '',
    authenticityStatus: baseline['authenticity_status'] as String? ?? 'unknown',
    productTypeId: baseline['product_type_id'] as int? ?? current.productTypeId,
    productTypeName: display['productTypeName'],
    brandId: baseline['brand_id'] as int?,
    brandName: display['brandName'],
    brandSlug: display['brandSlug'],
    originCountryId: baseline['origin_country_id'] as int?,
    originCountryName: display['originCountryName'],
    variantCount: current.variantCount,
    attributeValueCount: current.attributeValueCount,
    optionValueCount: current.optionValueCount,
  );
}
