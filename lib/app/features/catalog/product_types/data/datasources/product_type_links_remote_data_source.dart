import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_option_set_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';

abstract interface class ProductTypeLinksRemoteDataSource {
  Future<ApiResult<List<ProductTypeSizeGroupLink>>> getSizeGroupLinks(int id);
  Future<ApiResult<List<ProductTypeAttributeLink>>> getAttributeLinks(int id);
  Future<ApiResult<List<ProductTypeOptionSetLink>>> getOptionSetLinks(int id);
  Future<ApiResult<List<ProductTypeCareInstructionLink>>>
  getCareInstructionLinks(int id);
  Future<ApiResult<List<ProductTypeLinkOption>>> getSizeGroupOptions();
  Future<ApiResult<List<ProductTypeLinkOption>>> getAttributeOptions();
  Future<ApiResult<List<ProductTypeLinkOption>>> getOptionSetOptions();
  Future<ApiResult<List<ProductTypeLinkOption>>> getCareInstructionOptions();
  Future<ApiResult<List<ProductTypeLinkOption>>> getGenderOptions();
  Future<ApiResult<Unit>> createSizeGroupLink(Map<String, dynamic> body);
  Future<ApiResult<Unit>> patchSizeGroupLink(int id, Map<String, dynamic> body);
  Future<ApiResult<Unit>> deleteSizeGroupLink(int id);
  Future<ApiResult<Unit>> deleteSizeGroupLinks(
    int productTypeId,
    List<int> linkIds,
  );
  Future<ApiResult<Unit>> createAttributeLink(Map<String, dynamic> body);
  Future<ApiResult<Unit>> createAttributeLinks(List<Map<String, dynamic>> bodies);
  Future<ApiResult<Unit>> patchAttributeLink(
    int productTypeId,
    int attributeId,
    Map<String, dynamic> body,
  );
  Future<ApiResult<Unit>> deleteAttributeLink(
    int productTypeId,
    int attributeId,
  );
  Future<ApiResult<Unit>> deleteAttributeLinks(
    int productTypeId,
    List<int> attributeIds,
  );
  Future<ApiResult<Unit>> createCareInstructionLink(Map<String, dynamic> body);
  Future<ApiResult<Unit>> createCareInstructionLinks(List<Map<String, dynamic>> bodies);
  Future<ApiResult<Unit>> patchCareInstructionLink(
    int productTypeId,
    int careInstructionId,
    Map<String, dynamic> body,
  );
  Future<ApiResult<Unit>> deleteCareInstructionLink(
    int productTypeId,
    int careInstructionId,
  );
  Future<ApiResult<Unit>> deleteCareInstructionLinks(
    int productTypeId,
    List<int> careInstructionIds,
  );
  Future<ApiResult<Unit>> deleteCareInstructionLinks(
    int productTypeId,
    List<int> careInstructionIds,
  );
  Future<ApiResult<Unit>> deleteAllProductTypeLinks(int productTypeId);
  Future<ApiResult<Unit>> createOptionSetLink(Map<String, dynamic> body);
  Future<ApiResult<Unit>> createOptionSetLinks(List<Map<String, dynamic>> bodies);
  Future<ApiResult<Unit>> patchOptionSetLink(
    int productTypeId,
    int optionSetId,
    Map<String, dynamic> body,
  );
  Future<ApiResult<Unit>> deleteOptionSetLink(
    int productTypeId,
    int optionSetId,
  );
  Future<ApiResult<Unit>> deleteOptionSetLinks(
    int productTypeId,
    List<int> optionSetIds,
  );
  Future<ApiResult<int>> getPublishedProductCount(int productTypeId);
}
