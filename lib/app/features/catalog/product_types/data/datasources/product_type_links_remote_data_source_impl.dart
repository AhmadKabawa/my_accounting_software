import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/product_types/data/datasources/product_type_links_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/product_types/data/product_type_links_endpoints.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_attribute_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_care_instruction_link.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/domain/entity/care_instruction.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_option_set_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';

class ProductTypeLinksRemoteDataSourceImpl
    implements ProductTypeLinksRemoteDataSource {
  const ProductTypeLinksRemoteDataSourceImpl(this._apiClient);

  final IApiClient _apiClient;

  @override
  Future<ApiResult<List<ProductTypeSizeGroupLink>>> getSizeGroupLinks(int id) =>
      _apiClient.get<List<ProductTypeSizeGroupLink>>(
        ProductTypeLinksEndpoints.sizeGroupLinks,
        queryParameters: {
          'select': ProductTypeLinksEndpoints.sizeGroupLinkSelect,
          'product_type_id': 'eq.$id',
          'order': 'sort_order.asc,id.asc',
        },
        fromJsonList: (rows) => rows
            .map((row) => _sizeGroupLink(row as Map<String, dynamic>))
            .toList(growable: false),
      );

  @override
  Future<ApiResult<List<ProductTypeAttributeLink>>> getAttributeLinks(int id) =>
      _apiClient.get<List<ProductTypeAttributeLink>>(
        ProductTypeLinksEndpoints.attributeLinks,
        queryParameters: {
          'select': ProductTypeLinksEndpoints.attributeLinkSelect,
          'product_type_id': 'eq.$id',
          'order': 'sort_order.asc,attribute_id.asc',
        },
        fromJsonList: (rows) => rows
            .map((row) => _attributeLink(row as Map<String, dynamic>))
            .toList(growable: false),
      );

  @override
  Future<ApiResult<List<ProductTypeCareInstructionLink>>>
  getCareInstructionLinks(int id) =>
      _apiClient.get<List<ProductTypeCareInstructionLink>>(
        ProductTypeLinksEndpoints.careInstructionLinks,
        queryParameters: {
          'select': ProductTypeLinksEndpoints.careInstructionLinkSelect,
          'product_type_id': 'eq.$id',
          'order': 'sort_order.asc,care_instruction_id.asc',
        },
        fromJsonList: (rows) => rows
            .map((row) => _careInstructionLink(row as Map<String, dynamic>))
            .toList(growable: false),
      );

  @override
  Future<ApiResult<List<ProductTypeOptionSetLink>>> getOptionSetLinks(int id) =>
      _apiClient.get<List<ProductTypeOptionSetLink>>(
        ProductTypeLinksEndpoints.optionSetLinks,
        queryParameters: {
          'select': ProductTypeLinksEndpoints.optionSetLinkSelect,
          'product_type_id': 'eq.$id',
          'order': 'sort_order.asc,option_set_id.asc',
        },
        fromJsonList: (rows) => rows
            .map((row) => _optionSetLink(row as Map<String, dynamic>))
            .toList(growable: false),
      );

  @override
  Future<ApiResult<List<ProductTypeLinkOption>>> getSizeGroupOptions() =>
      _getOptions(
        ProductTypeLinksEndpoints.sizeGroups,
        'id,name,code,is_active,size_systems(name)',
        (json) => _option(json, detail: _embeddedName(json['size_systems'])),
      );

  @override
  Future<ApiResult<List<ProductTypeLinkOption>>> getAttributeOptions() =>
      _getOptions(
        ProductTypeLinksEndpoints.attributes,
        'id,name,code,is_active,data_type',
        (json) => _option(json, detail: json['data_type'] as String?),
      );

  @override
  Future<ApiResult<List<ProductTypeLinkOption>>> getOptionSetOptions() =>
      _getOptions(
        ProductTypeLinksEndpoints.optionSets,
        'id,name,code,is_active',
        _option,
      );

  @override
  Future<ApiResult<List<ProductTypeLinkOption>>> getCareInstructionOptions() =>
      _getOptions(
        ProductTypeLinksEndpoints.careInstructions,
        'id,name,code,is_active,care_type',
        (json) => _option(json, detail: json['care_type'] as String?),
      );

  @override
  Future<ApiResult<List<ProductTypeLinkOption>>> getGenderOptions() =>
      _getOptions(
        ProductTypeLinksEndpoints.genders,
        'id,name,code,is_active',
        _option,
      );

  Future<ApiResult<List<ProductTypeLinkOption>>> _getOptions(
    AppEndpoint endpoint,
    String select,
    ProductTypeLinkOption Function(Map<String, dynamic>) parse,
  ) => _apiClient.get<List<ProductTypeLinkOption>>(
    endpoint,
    queryParameters: {
      'select': select,
      'is_active': 'eq.true',
      'order': 'name.asc,id.asc',
    },
    fromJsonList: (rows) => rows
        .map((row) => parse(row as Map<String, dynamic>))
        .toList(growable: false),
  );

  @override
  Future<ApiResult<Unit>> createSizeGroupLink(Map<String, dynamic> body) =>
      _write(
        ProductTypeLinksEndpoints.sizeGroupLinks,
        body: body,
        method: _WriteMethod.post,
      );

  @override
  Future<ApiResult<Unit>> patchSizeGroupLink(
    int id,
    Map<String, dynamic> body,
  ) => _write(
    ProductTypeLinksEndpoints.sizeGroupLinks,
    query: {'id': 'eq.$id'},
    body: body,
    method: _WriteMethod.patch,
  );

  @override
  Future<ApiResult<Unit>> deleteSizeGroupLink(int id) => _write(
    ProductTypeLinksEndpoints.sizeGroupLinks,
    query: {'id': 'eq.$id'},
    method: _WriteMethod.delete,
  );

  @override
  Future<ApiResult<Unit>> deleteSizeGroupLinks(
    int productTypeId,
    List<int> linkIds,
  ) {
    if (linkIds.isEmpty) return Future.value(ApiSuccess<Unit>(unit));
    return _write(
      ProductTypeLinksEndpoints.sizeGroupLinks,
      query: {
        'product_type_id': 'eq.$productTypeId',
        'id': 'in.(${linkIds.join(',')})',
      },
      method: _WriteMethod.delete,
    );
  }

  @override
  Future<ApiResult<Unit>> createAttributeLink(Map<String, dynamic> body) =>
      _write(
        ProductTypeLinksEndpoints.attributeLinks,
        body: body,
        method: _WriteMethod.post,
      );

  @override
  Future<ApiResult<Unit>> createAttributeLinks(List<Map<String, dynamic>> bodies) =>
      bodies.isEmpty
          ? Future.value(ApiSuccess<Unit>(unit))
          : _write(ProductTypeLinksEndpoints.attributeLinks, body: bodies, method: _WriteMethod.post);

  @override
  Future<ApiResult<Unit>> patchAttributeLink(
    int productTypeId,
    int attributeId,
    Map<String, dynamic> body,
  ) => _write(
    ProductTypeLinksEndpoints.attributeLinks,
    query: {
      'product_type_id': 'eq.$productTypeId',
      'attribute_id': 'eq.$attributeId',
    },
    body: body,
    method: _WriteMethod.patch,
  );

  @override
  Future<ApiResult<Unit>> deleteAttributeLink(
    int productTypeId,
    int attributeId,
  ) => _write(
    ProductTypeLinksEndpoints.attributeLinks,
    query: {
      'product_type_id': 'eq.$productTypeId',
      'attribute_id': 'eq.$attributeId',
    },
    method: _WriteMethod.delete,
  );

  @override
  Future<ApiResult<Unit>> deleteAttributeLinks(
    int productTypeId,
    List<int> attributeIds,
  ) {
    if (attributeIds.isEmpty) return Future.value(ApiSuccess<Unit>(unit));
    return _write(
      ProductTypeLinksEndpoints.attributeLinks,
      query: {
        'product_type_id': 'eq.$productTypeId',
        'attribute_id': 'in.(${attributeIds.join(',')})',
      },
      method: _WriteMethod.delete,
    );
  }

  @override
  Future<ApiResult<Unit>> createCareInstructionLink(
    Map<String, dynamic> body,
  ) => _write(
    ProductTypeLinksEndpoints.careInstructionLinks,
    body: body,
    method: _WriteMethod.post,
  );

  @override
  Future<ApiResult<Unit>> createCareInstructionLinks(List<Map<String, dynamic>> bodies) =>
      bodies.isEmpty
          ? Future.value(ApiSuccess<Unit>(unit))
          : _write(ProductTypeLinksEndpoints.careInstructionLinks, body: bodies, method: _WriteMethod.post);

  @override
  Future<ApiResult<Unit>> patchCareInstructionLink(
    int productTypeId,
    int careInstructionId,
    Map<String, dynamic> body,
  ) => _write(
    ProductTypeLinksEndpoints.careInstructionLinks,
    query: {
      'product_type_id': 'eq.$productTypeId',
      'care_instruction_id': 'eq.$careInstructionId',
    },
    body: body,
    method: _WriteMethod.patch,
  );

  @override
  Future<ApiResult<Unit>> deleteCareInstructionLink(
    int productTypeId,
    int careInstructionId,
  ) => _write(
    ProductTypeLinksEndpoints.careInstructionLinks,
    query: {
      'product_type_id': 'eq.$productTypeId',
      'care_instruction_id': 'eq.$careInstructionId',
    },
    method: _WriteMethod.delete,
  );

  @override
  Future<ApiResult<Unit>> deleteCareInstructionLinks(
    int productTypeId,
    List<int> careInstructionIds,
  ) {
    if (careInstructionIds.isEmpty) return Future.value(ApiSuccess<Unit>(unit));
    return _write(
      ProductTypeLinksEndpoints.careInstructionLinks,
      query: {
        'product_type_id': 'eq.$productTypeId',
        'care_instruction_id': 'in.(${careInstructionIds.join(',')})',
      },
      method: _WriteMethod.delete,
    );
  }

  @override
  Future<ApiResult<Unit>> deleteCareInstructionLinks(
    int productTypeId,
    List<int> careInstructionIds,
  ) {
    if (careInstructionIds.isEmpty) return Future.value(ApiSuccess<Unit>(unit));
    return _write(
      ProductTypeLinksEndpoints.careInstructionLinks,
      query: {
        'product_type_id': 'eq.$productTypeId',
        'care_instruction_id': 'in.(${careInstructionIds.join(',')})',
      },
      method: _WriteMethod.delete,
    );
  }

  @override
  Future<ApiResult<Unit>> deleteAllProductTypeLinks(int productTypeId) async {
    final query = {'product_type_id': 'eq.$productTypeId'};
    final results = await Future.wait([
      _write(
        ProductTypeLinksEndpoints.sizeGroupLinks,
        query: query,
        method: _WriteMethod.delete,
      ),
      _write(
        ProductTypeLinksEndpoints.attributeLinks,
        query: query,
        method: _WriteMethod.delete,
      ),
      _write(
        ProductTypeLinksEndpoints.optionSetLinks,
        query: query,
        method: _WriteMethod.delete,
      ),
      _write(
        ProductTypeLinksEndpoints.careInstructionLinks,
        query: query,
        method: _WriteMethod.delete,
      ),
    ]);
    for (final result in results) {
      if (result is ApiFailure<Unit>) return result;
    }
    return ApiSuccess<Unit>(unit);
  }

  @override
  Future<ApiResult<Unit>> createOptionSetLink(Map<String, dynamic> body) =>
      _write(
        ProductTypeLinksEndpoints.optionSetLinks,
        body: body,
        method: _WriteMethod.post,
      );

  @override
  Future<ApiResult<Unit>> createOptionSetLinks(List<Map<String, dynamic>> bodies) =>
      bodies.isEmpty
          ? Future.value(ApiSuccess<Unit>(unit))
          : _write(ProductTypeLinksEndpoints.optionSetLinks, body: bodies, method: _WriteMethod.post);

  @override
  Future<ApiResult<Unit>> patchOptionSetLink(
    int productTypeId,
    int optionSetId,
    Map<String, dynamic> body,
  ) => _write(
    ProductTypeLinksEndpoints.optionSetLinks,
    query: {
      'product_type_id': 'eq.$productTypeId',
      'option_set_id': 'eq.$optionSetId',
    },
    body: body,
    method: _WriteMethod.patch,
  );

  @override
  Future<ApiResult<Unit>> deleteOptionSetLink(
    int productTypeId,
    int optionSetId,
  ) => _write(
    ProductTypeLinksEndpoints.optionSetLinks,
    query: {
      'product_type_id': 'eq.$productTypeId',
      'option_set_id': 'eq.$optionSetId',
    },
    method: _WriteMethod.delete,
  );

  @override
  Future<ApiResult<Unit>> deleteOptionSetLinks(
    int productTypeId,
    List<int> optionSetIds,
  ) {
    if (optionSetIds.isEmpty) return Future.value(ApiSuccess<Unit>(unit));
    return _write(
      ProductTypeLinksEndpoints.optionSetLinks,
      query: {
        'product_type_id': 'eq.$productTypeId',
        'option_set_id': 'in.(${optionSetIds.join(',')})',
      },
      method: _WriteMethod.delete,
    );
  }

  Future<ApiResult<Unit>> _write(
    AppEndpoint endpoint, {
    Map<String, dynamic>? query,
    Object? body,
    required _WriteMethod method,
  }) {
    final options = Options(headers: {'Prefer': 'return=minimal'});
    return switch (method) {
      _WriteMethod.post => _apiClient.post<Unit>(
        endpoint,
        data: body,
        options: options,
        fromJson: (_) => unit,
      ),
      _WriteMethod.patch => _apiClient.patch<Unit>(
        endpoint,
        queryParameters: query,
        data: body,
        options: options,
        fromJson: (_) => unit,
      ),
      _WriteMethod.delete => _apiClient.delete(
        endpoint,
        queryParameters: query,
        options: options,
      ),
    };
  }

  @override
  Future<ApiResult<int>> getPublishedProductCount(int productTypeId) async {
    final result = await _apiClient.getPaginated<_CountRow>(
      ProductTypeLinksEndpoints.products,
      fromJson: (json) => _CountRow(json['id'] as int),
      page: 1,
      limit: 1,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': 'id',
        'product_type_id': 'eq.$productTypeId',
        'status': 'eq.published',
      },
    );
    return result.when(
      success: (page) => ApiSuccess(page.totalCount),
      failure: ApiFailure<int>.new,
    );
  }

  ProductTypeLinkOption _option(Map<String, dynamic> json, {String? detail}) =>
      ProductTypeLinkOption(
        id: json['id'] as int,
        name: json['name'] as String,
        code: json['code'] as String,
        isActive: json['is_active'] as bool? ?? true,
        detail: detail,
      );

  ProductTypeSizeGroupLink _sizeGroupLink(Map<String, dynamic> json) {
    final group = _embedded(json['size_groups']);
    final gender = _embedded(json['genders']);
    return ProductTypeSizeGroupLink(
      id: json['id'] as int,
      sizeGroupId: json['size_group_id'] as int,
      sizeGroupName: group['name'] as String? ?? '',
      sizeGroupCode: group['code'] as String? ?? '',
      sizeSystemName: _embeddedName(group['size_systems']),
      genderId: json['gender_id'] as int?,
      genderName: gender['name'] as String?,
      isDefault: json['is_default'] as bool? ?? false,
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }

  ProductTypeAttributeLink _attributeLink(Map<String, dynamic> json) {
    final attribute = _embedded(json['attributes']);
    return ProductTypeAttributeLink(
      attributeId: json['attribute_id'] as int,
      name: attribute['name'] as String? ?? '',
      code: attribute['code'] as String? ?? '',
      dataType: attribute['data_type'] as String? ?? '',
      isRequired: json['is_required'] as bool? ?? false,
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }

  ProductTypeCareInstructionLink _careInstructionLink(
    Map<String, dynamic> json,
  ) {
    final instruction = _embedded(json['care_instructions']);
    final careType = CareType.tryParse(instruction['care_type'] as String?);
    if (careType == null) {
      throw const FormatException('Unknown care instruction type');
    }
    return ProductTypeCareInstructionLink(
      careInstruction: CareInstruction(
        id: instruction['id'] as int,
        name: instruction['name'] as String? ?? '',
        code: instruction['code'] as String? ?? '',
        careType: careType,
        description: instruction['description'] as String?,
        isActive: instruction['is_active'] as bool? ?? true,
        sortOrder: instruction['sort_order'] as int? ?? 0,
      ),
      isRequired: json['is_required'] as bool? ?? false,
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }

  ProductTypeOptionSetLink _optionSetLink(Map<String, dynamic> json) {
    final optionSet = _embedded(json['option_sets']);
    return ProductTypeOptionSetLink(
      optionSetId: json['option_set_id'] as int,
      name: optionSet['name'] as String? ?? '',
      code: optionSet['code'] as String? ?? '',
      isRequired: json['is_required'] as bool? ?? false,
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> _embedded(dynamic value) =>
      value is Map<String, dynamic> ? value : const {};

  String? _embeddedName(dynamic value) {
    final embedded = _embedded(value);
    return embedded['name'] as String?;
  }
}

enum _WriteMethod { post, patch, delete }

class _CountRow {
  const _CountRow(this.id);

  final int id;
}
