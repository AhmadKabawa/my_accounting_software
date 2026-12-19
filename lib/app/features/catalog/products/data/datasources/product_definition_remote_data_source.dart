import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_definition_save_result_model.dart';
import 'package:accounting_software/app/features/catalog/products/data/models/product_model_code_suggestion_model.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';

abstract interface class ProductDefinitionRemoteDataSource {
  Future<ApiResult<ProductModelCodeSuggestionModel>> suggestModelCode(
    int? brandId,
  );

  Future<ApiResult<ProductDefinitionSaveResultModel>> save(
    ProductDefinitionSaveCommand command,
  );
}
