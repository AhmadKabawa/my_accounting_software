import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/storage/storage_image_uploader.dart';
import 'package:accounting_software/app/features/catalog/collections/data/datasources/collections_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/collections/data/repositories/collections_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/entity/collection_list_query.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/usecase/get_collections_use_case.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _CollectionsApi implements IApiClient {
  late AppEndpoint endpoint;
  late Map<String, dynamic> parameters;
  late int requestedPage;
  late int requestedLimit;

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
    PaginatedParser parser = PaginatedParserPresets.standard,
    int page = 1,
    int limit = 20,
  }) async {
    endpoint = path;
    parameters = queryParameters!;
    requestedPage = page;
    requestedLimit = limit;
    return ApiSuccess(
      PaginatedResult<T>(
        items: [],
        totalCount: 0,
        currentPage: page,
        totalPages: 1,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('collection schedule requests follow the fixed UTC+03 day boundary', () async {
    final before = DateTime.utc(2026, 12, 31, 20, 59, 59);
    final after = DateTime.utc(2026, 12, 31, 21);
    for (final (instant, day) in [
      (before, '2026-12-31'),
      (after, '2027-01-01'),
      (after.toLocal(), '2027-01-01'),
    ]) {
      final api = _CollectionsApi();
      final source = CollectionsRemoteDataSourceImpl(
        api,
        StorageImageUploader(api),
        now: () => instant,
      );
      final getCollections = GetCollectionsUseCase(
        CollectionsRepositoryImpl(source),
      );

      for (final schedule in CollectionScheduleFilter.values) {
        final result = await getCollections(
          CollectionListQuery(schedule: schedule, page: 2, pageSize: 10),
        );
        expect(result.isRight(), isTrue);
        expect(api.endpoint.toStringPath(), '/rest/v1/collections');
        expect(api.requestedPage, 2);
        expect(api.requestedLimit, 10);
        final expected = switch (schedule) {
          CollectionScheduleFilter.all => <String, String>{},
          CollectionScheduleFilter.upcoming => {'start_date': 'gt.$day'},
          CollectionScheduleFilter.ongoing => {
            'and': '(or(start_date.is.null,start_date.lte.$day),'
                'or(end_date.is.null,end_date.gte.$day))',
          },
          CollectionScheduleFilter.ended => {'end_date': 'lt.$day'},
        };
        final actual = {
          for (final key in ['start_date', 'and', 'end_date'])
            if (api.parameters.containsKey(key)) key: api.parameters[key],
        };
        expect(actual, expected, reason: '$schedule at $instant');
      }
    }
  });
}
