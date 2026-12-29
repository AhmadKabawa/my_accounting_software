import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/sales/data/sales_json.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_query.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';

final class SalesRepositoryImpl implements SalesRepository {
  const SalesRepositoryImpl(this._client);

  final IApiClient _client;

  Future<Either<Failure, T>> _rpc<T>(
    String name,
    SalesJson payload,
    T Function(SalesJson) decode,
  ) async => (await _client.post<T>(
    AppEndpoint('/rest/v1/rpc/${encodePathSegment(name)}'),
    data: payload,
    fromJson: decode,
  )).toEither();

  @override
  Future<Either<Failure, SalesPage>> search(SalesQuery query) => _rpc(
    'get_sales_history',
    {
      'p_query': {
        'returns': query.returns,
        'search': query.search,
        'offset': (query.page - 1) * query.pageSize,
        'limit': query.pageSize,
        'sort': query.sort.name,
        'ascending': query.ascending,
        for (final entry in query.effectiveFilters.entries)
          entry.key.field: entry.value.id,
        if (query.from case final date?)
          'from': DateTime.utc(
            date.year,
            date.month,
            date.day,
          ).subtract(const Duration(hours: 3)).toIso8601String(),
        if (query.to case final date?)
          'until': DateTime.utc(
            date.year,
            date.month,
            date.day + 1,
          ).subtract(const Duration(hours: 3)).toIso8601String(),
      },
    },
    (json) => (
      page: _page(json, query.page, query.pageSize, salesRow),
      secondaryCount: json['secondary_count'] as int,
    ),
  );

  @override
  Future<Either<Failure, PaginatedResult<SalesFilterOption>>> options(
    SalesFilter filter, {
    required bool returns,
    required int page,
    required String search,
  }) => _rpc(
    'get_sales_history_options',
    {
      'p_query': {
        'kind': filter.name,
        'returns': returns,
        'search': search,
        'offset': (page - 1) * 40,
      },
    },
    (json) => _page(
      json,
      page,
      40,
      (row) => (id: row['id'] as String, label: row['label'] as String),
    ),
  );

  @override
  Future<Either<Failure, SalesHistoryDocument>> document(
    int id, {
    required bool returns,
  }) async {
    final result = await _rpc<SalesHistoryDocument?>(
      'get_sales_history_document',
      {'p_id': id, 'p_returns': returns},
      (json) => json.isEmpty ? null : salesDocument(json),
    );
    return result.fold(
      Left.new,
      (document) =>
          document == null ? const Left(NotFoundFailure()) : Right(document),
    );
  }

  @override
  Future<Either<Failure, SalesReturnContext>> returnContext(int saleId) async {
    final result = await _rpc<SalesReturnContext?>(
      'get_sale_return_context',
      {'p_sale_id': saleId},
      (json) => json.isEmpty ? null : salesReturnContext(json),
    );
    return result.fold(
      Left.new,
      (context) =>
          context == null ? const Left(NotFoundFailure()) : Right(context),
    );
  }

  @override
  Future<Either<Failure, PostedSalesReturn>> submit(
    SalesReturnRequest request,
  ) => _rpc(
    'create_and_post_sales_return',
    {'p_request': salesReturnPayload(request)},
    (json) => (
      id: json['return_id'] as int,
      number: json['return_number'] as String,
      amount: Money.fromRaw(json['total_refund'], request.currencyId),
      paymentId: json['payment_id'] as int?,
      customer: json['customer'] as String?,
    ),
  );

  @override
  Future<Either<Failure, PaginatedResult<ReturnCustomer>>> returnCustomers({
    required String search,
    required int page,
  }) => _returnCustomerPage(search: search, page: page);

  Future<Either<Failure, PaginatedResult<ReturnCustomer>>> _returnCustomerPage({
    String search = '',
    int page = 1,
    int? id,
  }) async {
    final term = PostgrestValue.escapeLike(search.trim());
    return (await _client.getPaginated<ReturnCustomer>(
      const AppEndpoint('/rest/v1/customers'),
      queryParameters: {
        'select': 'id,party:parties!inner(name,phone)',
        'is_active': 'eq.true',
        'party.is_active': 'eq.true',
        'order': 'party(name).asc,id.asc',
        if (id != null) 'id': 'eq.$id',
        if (term.isNotEmpty)
          'party.or': '(name.ilike."*$term*",phone.ilike."*$term*")',
      },
      fromJson: (row) {
        final party = row['party'] as SalesJson;
        return (
          id: row['id'] as int,
          label: party['name'] as String,
          phone: party['phone'] as String?,
        );
      },
      page: page,
      limit: id == null ? 25 : 1,
    )).toEither();
  }

  @override
  Future<Either<Failure, ReturnCustomer>> quickAddReturnCustomer({
    required String name,
    required String phone,
    required bool canRead,
  }) async {
    final created = await _rpc<ReturnCustomer>(
      'quick_add_customer',
      {'p_name': name, 'p_phone': phone},
      (json) => (
        id: json['customer_id'] as int,
        label: json['existing'] == true ? phone : name,
        phone: phone,
      ),
    );
    if (!canRead) return created;
    return created.fold((error) async => Left(error), (customer) async {
      final active = await _returnCustomerPage(id: customer.id);
      return active.flatMap((page) {
        final match = page.items
            .where((row) => row.id == customer.id)
            .firstOrNull;
        return match == null ? const Left(NotFoundFailure()) : Right(match);
      });
    });
  }

  PaginatedResult<T> _page<T>(
    SalesJson json,
    int page,
    int size,
    T Function(SalesJson) decode,
  ) {
    final count = json['count'] as int;
    return PaginatedResult(
      items: salesRows(json, 'rows').map(decode).toList(growable: false),
      totalCount: count,
      currentPage: page,
      totalPages: (count + size - 1) ~/ size,
    );
  }
}
