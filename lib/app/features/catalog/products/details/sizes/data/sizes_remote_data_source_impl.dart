import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/size_suggestion_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';
import 'sizes_endpoint.dart';
import 'sizes_remote_data_source.dart';

class SizesRemoteDataSourceImpl implements SizesRemoteDataSource {
  const SizesRemoteDataSourceImpl(this._api);
  final IApiClient _api;

  Future<ApiResult<List<Map<String, dynamic>>>> _rows(
    AppEndpoint endpoint,
    Map<String, dynamic> query,
  ) => _api.get<List<Map<String, dynamic>>>(
    endpoint,
    queryParameters: query,
    fromJsonList: (items) =>
        items.whereType<Map<String, dynamic>>().toList(growable: false),
    requiresAuth: true,
  );

  @override
  Future<ApiResult<SizesSectionData>> load(int productId) async {
    final productResult = await _rows(ProductSizesEndpoint.products, {
      'select': 'product_type_id',
      'id': 'eq.$productId',
      'limit': '1',
    });
    if (productResult case ApiFailure<List<Map<String, dynamic>>>(
      :final exception,
    ))
      return ApiFailure<SizesSectionData>(exception);
    final productRows =
        (productResult as ApiSuccess<List<Map<String, dynamic>>>).data;
    final typeId = productRows.isEmpty
        ? null
        : _int(productRows.first['product_type_id']);

    final genderResult = await _rows(ProductSizesEndpoint.productGenders, {
      'select': 'gender_id',
      'product_id': 'eq.$productId',
    });
    if (genderResult case ApiFailure<List<Map<String, dynamic>>>(
      :final exception,
    ))
      return ApiFailure<SizesSectionData>(exception);
    final genderIds = (genderResult as ApiSuccess<List<Map<String, dynamic>>>)
        .data
        .map((row) => _int(row['gender_id']))
        .whereType<int>()
        .toSet();

    final groupsResult = await _rows(ProductSizesEndpoint.groups, {
      'select': 'id,name,code,gender_id,is_active',
      'order': 'name.asc,id.asc',
    });
    if (groupsResult case ApiFailure<List<Map<String, dynamic>>>(
      :final exception,
    ))
      return ApiFailure<SizesSectionData>(exception);
    final groups = (groupsResult as ApiSuccess<List<Map<String, dynamic>>>).data
        .map(
          (row) => ProductSizeGroup(
            id: _int(row['id']) ?? 0,
            name: row['name'] as String? ?? '',
            code: row['code'] as String? ?? '',
            genderId: _int(row['gender_id']),
            isActive: row['is_active'] as bool? ?? false,
          ),
        )
        .where((group) => group.id > 0)
        .toList(growable: false);

    final sizesResult = await _rows(ProductSizesEndpoint.sizes, {
      'select': 'id,size_group_id,name,code,sort_order,is_active',
      'order': 'size_group_id.asc,sort_order.asc,id.asc',
    });
    if (sizesResult case ApiFailure<List<Map<String, dynamic>>>(
      :final exception,
    ))
      return ApiFailure<SizesSectionData>(exception);
    final sizes = (sizesResult as ApiSuccess<List<Map<String, dynamic>>>).data
        .map(
          (row) => ProductSizeOption(
            id: _int(row['id']) ?? 0,
            groupId: _int(row['size_group_id']) ?? 0,
            name: row['name'] as String? ?? '',
            code: row['code'] as String? ?? '',
            sortOrder: _int(row['sort_order']) ?? 0,
            isActive: row['is_active'] as bool? ?? false,
          ),
        )
        .where((size) => size.id > 0 && size.groupId > 0)
        .toList(growable: false);

    final productGroupsResult =
        await _rows(ProductSizesEndpoint.productGroups, {
          'select': 'size_group_id,sort_order',
          'product_id': 'eq.$productId',
          'order': 'sort_order.asc,size_group_id.asc',
        });
    if (productGroupsResult case ApiFailure<List<Map<String, dynamic>>>(
      :final exception,
    ))
      return ApiFailure<SizesSectionData>(exception);
    final selectedGroups =
        (productGroupsResult as ApiSuccess<List<Map<String, dynamic>>>).data
            .map((row) => _int(row['size_group_id']))
            .whereType<int>()
            .toSet();

    final productSizesResult = await _rows(ProductSizesEndpoint.productSizes, {
      'select': 'size_id',
      'product_id': 'eq.$productId',
    });
    if (productSizesResult case ApiFailure<List<Map<String, dynamic>>>(
      :final exception,
    ))
      return ApiFailure<SizesSectionData>(exception);
    final selectedSizes =
        (productSizesResult as ApiSuccess<List<Map<String, dynamic>>>).data
            .map((row) => _int(row['size_id']))
            .whereType<int>()
            .toSet();

    final variantsResult = await _rows(ProductSizesEndpoint.variants, {
      'select': 'size_id',
      'product_id': 'eq.$productId',
      'size_id': 'not.is.null',
    });
    if (variantsResult case ApiFailure<List<Map<String, dynamic>>>(
      :final exception,
    ))
      return ApiFailure<SizesSectionData>(exception);
    final variantSizes =
        (variantsResult as ApiSuccess<List<Map<String, dynamic>>>).data
            .map((row) => _int(row['size_id']))
            .whereType<int>()
            .toSet();

    var links = <SizeGroupSuggestionLink>[];
    if (typeId != null) {
      final linksResult = await _rows(ProductSizesEndpoint.typeGroups, {
        'select': 'size_group_id,gender_id,sort_order',
        'product_type_id': 'eq.$typeId',
        'order': 'sort_order.asc,id.asc',
      });
      if (linksResult case ApiFailure<List<Map<String, dynamic>>>(
        :final exception,
      ))
        return ApiFailure<SizesSectionData>(exception);
      links = (linksResult as ApiSuccess<List<Map<String, dynamic>>>).data
          .map(
            (row) => SizeGroupSuggestionLink(
              sizeGroupId: _int(row['size_group_id']) ?? 0,
              genderId: _int(row['gender_id']),
              sortOrder: _int(row['sort_order']) ?? 0,
            ),
          )
          .where((link) => link.sizeGroupId > 0)
          .toList(growable: false);
    }

    return ApiSuccess(
      SizesSectionData(
        groups: groups,
        sizes: sizes,
        selectedGroupIds: selectedGroups,
        selectedSizeIds: selectedSizes,
        variantSizeIds: variantSizes,
        productTypeId: typeId,
        genderIds: genderIds,
        suggestionLinks: links,
      ),
    );
  }

  @override
  Future<ApiResult<List<SizeGroupSuggestionLink>>> getSuggestionLinks(
    int productTypeId,
  ) async {
    final result = await _rows(ProductSizesEndpoint.typeGroups, {
      'select': 'size_group_id,gender_id,sort_order',
      'product_type_id': 'eq.$productTypeId',
      'order': 'sort_order.asc,id.asc',
    });
    if (result case ApiFailure<List<Map<String, dynamic>>>(:final exception)) {
      return ApiFailure<List<SizeGroupSuggestionLink>>(exception);
    }
    final links = (result as ApiSuccess<List<Map<String, dynamic>>>).data
        .map(
          (row) => SizeGroupSuggestionLink(
            sizeGroupId: _int(row['size_group_id']) ?? 0,
            genderId: _int(row['gender_id']),
            sortOrder: _int(row['sort_order']) ?? 0,
          ),
        )
        .where((link) => link.sizeGroupId > 0)
        .toList(growable: false);
    return ApiSuccess(links);
  }

  static int? _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
