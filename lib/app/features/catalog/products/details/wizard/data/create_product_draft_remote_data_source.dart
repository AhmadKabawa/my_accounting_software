import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_command.dart';

abstract interface class CreateProductDraftRemoteDataSource {
  Future<ApiResult<CreateProductDraftModel>> create(
    CreateProductDraftCommand command,
  );
}
