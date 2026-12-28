import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:dartz/dartz.dart';

import '../domain/org_pos_failure_keys.dart';
import '../domain/org_pos_models.dart';
import '../domain/org_pos_repository.dart';

class OrgPosRepositoryImpl implements OrgPosRepository {
  const OrgPosRepositoryImpl(
    this._api,
    this._cashboxes,
    this._organization,
    this._newRequest,
  );

  final IApiClient _api;
  final OrgPosCashboxLookup _cashboxes;
  final OrgRepository _organization;
  final String Function() _newRequest;
  static const _optionPageSize = 25;

  AppEndpoint _rpc(String name) => AppEndpoint('/rest/v1/rpc/$name');

  @override
  String newCreationRequest() => _newRequest();

  Either<Failure, T> _result<T>(ApiResult<T> result) => result.when(
    success: Right.new,
    failure: (error) {
      if (error is ApiException && error.details != null) {
        for (final key in OrgPosFailureKey.values) {
          if (key.detail == error.details) {
            return Left(ValidationFailure(messageKey: key));
          }
        }
      }
      return Left(ExceptionMapper.map(error));
    },
  );

  @override
  Future<Either<Failure, OrgPosPage>> list(
    int branch,
    OrgPosTab tab,
    OrgPosQuery query,
  ) => _read(branch, tab, query);

  Future<Either<Failure, OrgPosPage>> _read(
    int branch,
    OrgPosTab tab,
    OrgPosQuery query, {
    String? status,
  }) async {
    final cashierTab = tab == OrgPosTab.cashiers;
    final order = query.sort.criteria.firstOrNull;
    return _result(
      await _api.post<OrgPosPage>(
        _rpc(cashierTab ? 'org_pos_cashiers' : 'org_pos_terminals'),
        data: {
          'p_branch': branch,
          if (cashierTab) 'p_terminal': query.terminal?.id,
          'p_search': query.search,
          'p_status': status ?? query.status?.name,
          'p_sort': order?.field.name ?? (cashierTab ? 'employeeName' : 'name'),
          'p_desc': order?.ascending == false,
          'p_limit': query.pageSize,
          'p_offset': (query.page - 1) * query.pageSize,
        },
        fromJson: (json) {
          final items = (json['items'] as List).cast<Map<String, dynamic>>();
          final counts = json['counts'] as Map<String, dynamic>;
          final total = json['total'] as int;
          return OrgPosPage(
            PaginatedResult(
              items: [
                for (final item in items)
                  cashierTab ? _cashier(item) : _terminal(item),
              ],
              totalCount: total,
              currentPage: query.page,
              totalPages: (total + query.pageSize - 1) ~/ query.pageSize,
            ),
            {
              for (final key in OrgPosStatus.values)
                if (counts[key.name] case final int value) key: value,
            },
          );
        },
      ),
    );
  }

  @override
  Future<Either<Failure, PaginatedResult<OrgPosReference<int>>>> options(
    int branch,
    OrgPosReferenceKind kind,
    String search,
    int page,
  ) async {
    switch (kind) {
      case OrgPosReferenceKind.cashbox:
        return _cashboxes(branch, search, page);
      case OrgPosReferenceKind.warehouse:
        final result = await _organization.warehouses(
          OrgQuery(active: true, sellable: true, search: search, page: page),
          branchId: branch,
        );
        return result.map(
          (r) => _map(r, (w) => OrgPosReference(w.id, w.name, w.code)),
        );
      case OrgPosReferenceKind.terminal:
        final result = await list(
          branch,
          OrgPosTab.terminals,
          OrgPosQuery(search: search, page: page),
        );
        return result.map(
          (r) => _map(r.rows, (row) => (row as OrgPosTerminal).reference),
        );
      case OrgPosReferenceKind.bank:
        final pattern = PostgrestValue.escapeLike(search.trim());
        return _result(
          await _api.getPaginated<OrgPosReference<int>>(
            const AppEndpoint('/rest/v1/bank_accounts'),
            fromJson: (row) => OrgPosReference(
              row['id'] as int,
              row['account_name'] as String,
            ),
            page: page,
            limit: _optionPageSize,
            parser: PaginatedParserPresets.supabase,
            queryParameters: {
              'select': 'id,account_name',
              'is_active': 'eq.true',
              'or': '(branch_id.eq.$branch,branch_id.is.null)',
              if (pattern.isNotEmpty) 'account_name': 'ilike."*$pattern*"',
              'order': 'account_name.asc,id.asc',
            },
          ),
        );
    }
  }

  @override
  Future<Either<Failure, PaginatedResult<OrgPosReference<String>>>>
  cashierOptions(int branch, String search, int page) async {
    final result = await _read(
      branch,
      OrgPosTab.cashiers,
      OrgPosQuery(
        search: search,
        page: page,
        sort: const SortCriteria.single(OrgPosSort.employeeName),
      ),
      status: 'eligible',
    );
    return result.map(
      (r) => _map(r.rows, (row) {
        final cashier = row as OrgPosCashier;
        return OrgPosReference(
          cashier.userId!,
          cashier.username!,
          cashier.employeeName,
        );
      }),
    );
  }

  @override
  Future<Either<Failure, int>> save(
    int branch,
    OrgPosDraft draft, {
    int? terminal,
    String? request,
  }) async => _result(
    await _api.post<int>(
      _rpc('org_pos_save_terminal'),
      data: {
        'p_branch': branch,
        'p_terminal': terminal,
        'p_request': request,
        'p_name': draft.name.trim(),
        'p_code': draft.code.trim(),
        'p_cashbox': draft.cashbox?.id,
        'p_warehouse': draft.warehouse?.id,
        'p_bank': draft.bank?.id,
        'p_initial_user': draft.initialUser?.id,
      },
    ),
  );

  @override
  Future<Either<Failure, Unit>> setStatus(
    int branch,
    int terminal,
    bool active,
  ) async => _result(
    await _api.post<bool>(
      _rpc('org_pos_set_terminal_status'),
      data: {'p_branch': branch, 'p_terminal': terminal, 'p_active': active},
    ),
  ).map((_) => unit);

  @override
  Future<Either<Failure, Unit>> changeAssignment(
    int branch,
    int terminal,
    String user,
    OrgPosAssignment operation,
  ) async => _result(
    await _api.post<bool>(
      _rpc('org_pos_set_assignment'),
      data: {
        'p_branch': branch,
        'p_terminal': terminal,
        'p_user': user,
        'p_operation': operation == OrgPosAssignment.makeDefault
            ? 'default'
            : operation.name,
      },
    ),
  ).map((_) => unit);

  static PaginatedResult<R> _map<T, R>(
    PaginatedResult<T> source,
    R Function(T) read,
  ) => PaginatedResult(
    items: source.items.map(read).toList(growable: false),
    totalCount: source.totalCount,
    currentPage: source.currentPage,
    totalPages: source.totalPages,
    totalIsExact: source.totalIsExact,
  );

  static OrgPosReference<int>? _reference(
    Map<String, dynamic> row,
    String id,
    String label,
  ) {
    final value = row[id] as int?;
    return value == null
        ? null
        : OrgPosReference(value, row[label] as String? ?? '#$value');
  }

  static OrgPosTerminal _terminal(Map<String, dynamic> row) => OrgPosTerminal(
    id: row['id'] as int,
    name: row['name'] as String,
    code: row['code'] as String,
    active: row['is_active'] as bool,
    hasOpenShift: row['has_open_shift'] as bool,
    cashbox: _reference(row, 'cashbox_id', 'cashbox_name'),
    warehouse: _reference(row, 'default_warehouse_id', 'warehouse_name'),
    bank: _reference(row, 'default_bank_account_id', 'bank_name'),
  );

  static OrgPosCashier _cashier(Map<String, dynamic> row) => OrgPosCashier(
    employeeId: row['employee_id'] as int,
    employeeName: row['employee_name'] as String,
    userId: row['user_id'] as String?,
    username: row['username'] as String?,
    assigned: row['assigned'] as bool,
    isDefault: row['is_default'] as bool,
    accountActive: row['account_active'] as bool,
    canAssign: row['can_assign'] as bool,
    canManageAssignment: row['can_manage_assignment'] as bool,
    hasOpenShift: row['has_open_shift'] as bool,
  );
}
