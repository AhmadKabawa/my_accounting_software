import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';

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
}
