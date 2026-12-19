import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/product_draft_endpoints.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_command.dart';

class CreateProductDraftRemoteDataSourceImpl
    implements CreateProductDraftRemoteDataSource {
  const CreateProductDraftRemoteDataSourceImpl(this._apiClient);
  final IApiClient _apiClient;

  @override
  Future<ApiResult<CreateProductDraftModel>> create(
    CreateProductDraftCommand command,
  ) => _apiClient.post<CreateProductDraftModel>(
    ProductDraftEndpoints.create,
    data: command.toJson(),
    fromJson: CreateProductDraftModel.fromJson,
    requiresAuth: true,
  );
}
