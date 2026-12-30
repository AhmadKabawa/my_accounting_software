import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:dartz/dartz.dart' show Unit;
import '../domain/assignments.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';

typedef _Row = Map<String, dynamic>;

class AssignmentsRemote implements AssignmentRepository {
  const AssignmentsRemote(this.api);
  final IApiClient api;
  AppEndpoint _path(Object target) => target is int
      ? const AppEndpoint('/rest/v1/pos_terminal_price_lists')
      : const AppEndpoint('/rest/v1/user_price_lists');
  String _key(Object target) => target is int ? 'pos_terminal_id' : 'user_id';
  _Row _filters(Object target, int id) => {
    _key(target): 'eq.$target',
    'price_list_id': 'eq.$id',
  };
  T _read<T>(ApiResult<T> result) =>
      result.toEither().fold((f) => throw f, (data) => data);
  Future<List<_Row>> _all(AppEndpoint path, _Row filters) async {
    final rows = <_Row>[];
    for (int page = 1; ; page++) {
      final result = _read(
        await api.getPaginated<_Row>(
          path,
          page: page,
          limit: 100,
          parser: PaginatedParserPresets.supabase,
          queryParameters: {'order': 'id', ...filters},
          fromJson: (v) => v,
        ),
      );
      rows.addAll(result.items);
      if (result.items.length < 100 ||
          result.totalIsExact && rows.length >= result.totalCount)
        return rows;
    }
  }

  @override
  Future<PriceChoices> choices({int? terminalBranch}) async {
    final rows = await _all(
      terminalBranch == null
          ? const AppEndpoint('/rest/v1/price_lists')
          : const AppEndpoint('/rest/v1/pos_terminals'),
      {
        'select': 'id,name,code',
        'order': 'name,id',
        if (terminalBranch != null) 'branch_id': 'eq.$terminalBranch',
        'is_active': 'eq.true',
      },
    );
    return {
      for (final row in rows)
        row['id'] as int: '${row["name"]} · ${row["code"]}',
    };
  }

  @override
  Future<ListLinks> read(Object target) async {
    final rows = await _all(_path(target), {
      'select': 'price_list_id,is_default',
      _key(target): 'eq.$target',
    });
    return {
      for (final row in rows)
        row['price_list_id'] as int: row['is_default'] as bool,
    };
  }

  @override
  Future<void> insert(Object target, int id) async {
    _read(
      await api.post<Unit>(
        _path(target),
        data: {_key(target): target, 'price_list_id': id, 'is_default': false},
      ),
    );
  }

  @override
  Future<void> toggle(Object target, int id, bool primary) async {
    _read(
      await api.patch<Unit>(
        _path(target),
        queryParameters: _filters(target, id),
        data: {'is_default': primary},
      ),
    );
  }

  @override
  Future<void> remove(Object target, int id) async {
    _read(
      await api.delete(_path(target), queryParameters: _filters(target, id)),
    );
  }
}
