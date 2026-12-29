import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/data/reorder_repository.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_level.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/reorder_query.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'reorder_fixtures.dart';

class _Api extends Fake implements IApiClient {
  final posts =
      <
        ({
          String path,
          Object? data,
          Map<String, dynamic>? params,
          Options? options,
        })
      >[];
  final deletes = <Map<String, dynamic>?>[];
  final pages = <Map<String, dynamic>>[];
  final paths = <String>[];
  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    posts.add((
      path: path.toStringPath(),
      data: data,
      params: queryParameters,
      options: options,
    ));
    return ApiSuccess(unit as T);
  }

  @override
  Future<ApiResult<Unit>> delete(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    deletes.add(queryParameters);
    return const ApiSuccess(unit);
  }

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
    PaginatedParser parser = PaginatedParserPresets.supabase,
    int page = 1,
    int limit = 25,
  }) async {
    paths.add(path.toStringPath());
    pages.add(queryParameters!);
    if (path.toStringPath() == ReorderRepository.view.toStringPath()) {
      return ApiSuccess(
        PaginatedResult(
          items: [
            for (final min in [null, '0'])
              fromJson({
                'variant_id': min == null ? 1 : 2,
                'warehouse_id': 1,
                'product_id': 3,
                'product_name': 'Product',
                'sku': 'SKU',
                'quantity_on_hand': '0',
                'quantity_reserved': '0',
                'quantity_available': '0',
                'quantity_incoming': '0',
                'min_quantity': min,
                'reorder_quantity': null,
                'below_min': false,
                'variant_active': true,
              }),
          ],
          totalCount: 2,
          currentPage: 1,
          totalPages: 1,
        ),
      );
    }
    return ApiSuccess(
      PaginatedResult(
        items: [
          fromJson({
            'variant_id': page,
            'min_quantity': '0',
            'reorder_quantity': null,
          }),
        ],
        totalCount: 2,
        currentPage: page,
        totalPages: 2,
      ),
    );
  }
}

void main() {
  test(
    'additive reorder view includes unconfigured and zero minimum rows',
    () async {
      final api = _Api();
      final result = await ReorderRepository(
        api,
      ).list(const ReorderQuery(warehouse: 1), fixtureScope());
      final rows = result
          .getOrElse(() => throw StateError('expected rows'))
          .items;
      expect(api.paths.single, '/rest/v1/v_reorder_levels');
      expect(rows.first.minimum, isNull);
      expect(rows.last.minimum.toString(), '0');
    },
  );
  test(
    'single warehouse-scoped bulk upsert with exact null and zero; deletes separate',
    () async {
      final api = _Api();
      final repo = ReorderRepository(api);
      final first = LevelEdit.fromRow(row())..minText = '0';
      final second = LevelEdit.fromRow(row(id: 2, min: null))..minText = '1.25';
      expect(
        (await repo.upsert(1, [first, second], fixtureScope())).isRight(),
        isTrue,
      );
      expect(api.posts, hasLength(1));
      expect(api.posts.single.path, '/rest/v1/variant_reorder_levels');
      expect(api.posts.single.params, {
        'on_conflict': 'variant_id,warehouse_id',
      });
      expect(
        api.posts.single.options!.headers!['Prefer'],
        'resolution=merge-duplicates,return=minimal',
      );
      expect(api.posts.single.data, [
        {
          'variant_id': 1,
          'warehouse_id': 1,
          'min_quantity': '0',
          'reorder_quantity': null,
        },
        {
          'variant_id': 2,
          'warehouse_id': 1,
          'min_quantity': '1.25',
          'reorder_quantity': null,
        },
      ]);
      expect((await repo.delete(1, [5, 6], fixtureScope())).isRight(), isTrue);
      expect(api.deletes.single, {
        'warehouse_id': 'eq.1',
        'variant_id': 'in.(5,6)',
      });
      expect((await repo.upsert(2, [first], fixtureScope())).isLeft(), isTrue);
      expect(
        (await repo.delete(1, [5], fixtureScope(manage: false))).isLeft(),
        isTrue,
      );
      first.minText = '-1';
      expect((await repo.upsert(1, [first], fixtureScope())).isLeft(), isTrue);
      expect(api.posts, hasLength(1));
      expect(api.deletes, hasLength(1));
    },
  );
  test('query applies all filters on server before stable pagination', () {
    final params = ReorderRepository.parameters(
      const ReorderQuery(
        warehouse: 1,
        search: 'test',
        category: 2,
        color: 3,
        size: 4,
        status: ReorderStatus.missing,
        sort: ReorderSort.shortage,
        ascending: false,
      ),
    );
    expect(params['warehouse_id'], 'eq.1');
    expect(params['or'], contains('barcode_search.ilike'));
    expect(params['category_ids'], 'cs.{2}');
    expect(params['color_ids'], 'cs.{3}');
    expect(params['size_id'], 'eq.4');
    expect(params['min_quantity'], 'is.null');
    expect(params['order'], 'shortage.desc,variant_id.asc');
    expect(params['select'], isNot(contains('cost')));
  });
  test(
    'copy source includes all pages and unauthorized warehouse never queried',
    () async {
      final api = _Api();
      final repo = ReorderRepository(api);
      final result = await repo.stored(2, fixtureScope());
      expect(result.getOrElse(() => []).map((r) => r.variantId), [1, 2]);
      expect(api.pages, hasLength(2));
      expect((await repo.stored(3, fixtureScope())).isLeft(), isTrue);
      expect(api.pages, hasLength(2));
    },
  );
}
