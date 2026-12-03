import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/data/basic_sections_endpoint.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/data/models/basic_sections_model.dart';

abstract interface class BasicSectionsRemoteDataSource {
  Future<ApiResult<BasicSectionsData?>> getProduct(int productId);
}

class BasicSectionsRemoteDataSourceImpl
    implements BasicSectionsRemoteDataSource {
  const BasicSectionsRemoteDataSourceImpl(this._apiClient);
  final IApiClient _apiClient;

  @override
  Future<ApiResult<BasicSectionsData?>> getProduct(int productId) =>
      _apiClient.get<BasicSectionsData?>(
        BasicSectionsEndpoint.product,
        queryParameters: {
          'select': 'id,name,slug,model_code,description,authenticity_status,product_type_id,brand_id,origin_country_id,product_types(name),brands(name,slug),countries(name),product_categories(category_id,is_primary,categories(id,name,parent_id)),product_genders(gender_id,genders(id,name)),product_variants(count),product_attribute_values(count),product_option_values(count)',
          'id': 'eq.$productId',
          'limit': '1',
        },
        fromJsonList: (rows) => rows.isEmpty
            ? null
            : BasicSectionsModel.fromJson(rows.first as Map<String, dynamic>),
        requiresAuth: true,
      );
}
