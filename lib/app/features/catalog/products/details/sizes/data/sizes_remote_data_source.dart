import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import '../domain/size_suggestion_resolver.dart';
import '../domain/sizes_section_data.dart';

abstract interface class SizesRemoteDataSource {
  Future<ApiResult<SizesSectionData>> load(int productId);

  Future<ApiResult<List<SizeGroupSuggestionLink>>> getSuggestionLinks(
    int productTypeId,
  );
}
