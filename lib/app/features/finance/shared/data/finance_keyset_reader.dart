import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

/// Keep reading until an empty page, even if Content-Range is unavailable or
/// the server caps a requested page. Never publish partial financial totals.
Future<Either<Failure, List<T>>> readFinanceKeyset<T>(
  IApiClient api,
  AppEndpoint endpoint, {
  required Map<String, dynamic> parameters,
  required T Function(Map<String, dynamic>) decode,
  required int Function(T) id,
  CancelToken? cancelToken,
  String idColumn = 'id',
}) async {
  final rows = <T>[];
  int? after;
  while (true) {
    final result = await api.getPaginated<T>(
      endpoint,
      fromJson: decode,
      queryParameters: {
        for (final entry in parameters.entries)
          if (after == null || entry.key != idColumn) entry.key: entry.value,
        'order': '$idColumn.asc',
        if (after != null && !parameters.containsKey(idColumn))
          idColumn: 'gt.$after',
        if (after != null && parameters.containsKey(idColumn))
          'and': '($idColumn.${parameters[idColumn]},$idColumn.gt.$after)',
      },
      parser: PaginatedParserPresets.supabase,
      page: 1,
      limit: 100,
      cancelToken: cancelToken,
    );
    final page = result.toEither();
    if (page.isLeft()) return page.map((_) => rows);
    final items = page.fold((_) => <T>[], (data) => data.items);
    if (items.isEmpty) return Right(List.unmodifiable(rows));
    for (final item in items) {
      final next = id(item);
      if (after != null && next <= after) {
        return Left(const UnexpectedFailure());
      }
      rows.add(item);
      after = next;
    }
  }
}
