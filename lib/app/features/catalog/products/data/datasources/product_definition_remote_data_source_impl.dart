import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/product_definition_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_definition_save_result_model.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_model_code_suggestion_model.dart';
import 'package:accounting_software/app/features/catalog/products/data/products_endpoint.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';

class ProductDefinitionRemoteDataSourceImpl
    implements ProductDefinitionRemoteDataSource {
  const ProductDefinitionRemoteDataSourceImpl(this._apiClient);

  final IApiClient _apiClient;

  @override
  Future<ApiResult<ProductModelCodeSuggestionModel>> suggestModelCode(
    int? brandId,
  ) => _apiClient.post<ProductModelCodeSuggestionModel>(
    ProductsEndpoint.suggestProductModelCode,
    data: {'p_brand_id': brandId},
    fromJson: ProductModelCodeSuggestionModel.fromJson,
    requiresAuth: true,
  );

  @override
  Future<ApiResult<ProductDefinitionSaveResultModel>> save(
    ProductDefinitionSaveCommand command,
  ) {
    final payload = Map<String, Object?>.of(command.payload);
    final inheritance = <Map<String, Object?>>[];
    if (payload['variants'] case final List variants) {
      payload['variants'] = [
        for (final row in variants)
          if (row case {'inheritance': final Map<String, Object?> copy})
            _extractInheritance(row as Map<String, Object?>, copy, inheritance)
          else
            row,
      ];
    }
    return _apiClient.post<ProductDefinitionSaveResultModel>(
      inheritance.isEmpty
          ? ProductsEndpoint.saveProductDefinition
          : ProductsEndpoint.saveProductWithInheritance,
      data: {
        'p_product_id': command.productId,
        // Backend compares timestamps at millisecond precision for Flutter Web.
        'p_expected_updated_at': command.expectedUpdatedAt
            .toUtc()
            .toIso8601String(),
        'p_payload': payload,
        if (inheritance.isNotEmpty) 'p_inheritance': inheritance,
      },
      fromJson: ProductDefinitionSaveResultModel.fromJson,
      requiresAuth: true,
    );
  }

  Map<String, Object?> _extractInheritance(
    Map<String, Object?> row,
    Map<String, Object?> copy,
    List<Map<String, Object?>> inheritance,
  ) {
    inheritance.add({...copy, 'temp_id': row['temp_id']});
    return Map.of(row)..remove('inheritance');
  }
}
