import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/parties/data/parties_endpoints.dart';
import 'package:accounting_software/app/features/parties/data/party_mapping.dart';
import 'package:accounting_software/app/features/parties/data/party_queries.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';

class PartiesRemote {
  const PartiesRemote(this.api);
  final IApiClient api;

  Future<ApiResult<PaginatedResult<T>>> _page<T>(
    AppEndpoint endpoint, T Function(Map<String, Object?>) decode,
    Map<String, Object?> filters, int page, int size,
  ) => api.getPaginated<T>(
    endpoint,
    fromJson: decode,
    parser: PaginatedParserPresets.supabase,
    queryParameters: filters,
    page: page,
    limit: size,
  );

  Future<ApiResult<PaginatedResult<PartyRole>>> roles(
    PartyKind kind, PartyQuery query, {int? id, int? partyId}
  ) => _page(
    PartiesEndpoints.role(kind),
    (json) => PartyMapping.role(kind, json),
    PartyQueries.roles(kind, query, id: id, partyId: partyId),
    query.page, query.pageSize,
  );

  Future<ApiResult<PaginatedResult<PartyIdentity>>> parties(
    String search, int page, {int? id}
  ) => _page(
    PartiesEndpoints.parties, PartyMapping.party,
    PartyQueries.parties(search, id: id), page, id == null ? 25 : 1,
  );

  Future<ApiResult<PaginatedResult<PartyReference>>> references(
    PartyReferenceKind kind, String search, int page, {int? supplierId}
  ) => _page(
    switch (kind) {
      PartyReferenceKind.currency => PartiesEndpoints.currencies,
      PartyReferenceKind.priceList => PartiesEndpoints.priceLists,
      PartyReferenceKind.invoice => PartiesEndpoints.invoices,
    },
    kind == PartyReferenceKind.invoice
        ? PartyMapping.invoice : PartyMapping.reference,
    PartyQueries.references(kind, search, supplierId: supplierId),
    page, 25,
  );

  Future<ApiResult<PaginatedResult<PartyBalance>>> balances(
    List<int> partyIds, int page,
  ) => _page(
    PartiesEndpoints.balances, PartyMapping.balance,
    {
      'select': PartyQueries.balanceFields,
      'party_id': 'in.(${partyIds.join(',')})',
      'order': 'party_id.asc,currency_id.asc',
    },
    page, 100,
  );

  Future<ApiResult<PaginatedResult<CustomerAddress>>> addresses(
    int customerId, int page, {int pageSize = 25}
  ) => _page(
    PartiesEndpoints.addresses, PartyMapping.address,
    {
      'select': PartyQueries.addressFields,
      'customer_id': 'eq.$customerId',
      'order': 'is_default.desc,id.asc',
    },
    page, pageSize,
  );

  Future<ApiResult<PaginatedResult<SupplierNote>>> notes(
    int supplierId, SupplierNoteStatus? status, int page, {int pageSize = 25}
  ) => _page(
    PartiesEndpoints.notes, PartyMapping.note,
    {
      'select': PartyQueries.noteFields,
      'supplier_id': 'eq.$supplierId',
      if (status != null) 'status': 'eq.${status.code}',
      'order': 'created_at.desc,id.desc',
    },
    page, pageSize,
  );

  Future<ApiResult<T>> _write<T>(
    AppEndpoint endpoint, Map<String, Object?> body,
    T Function(Map<String, Object?>) decode, {
    Map<String, Object?>? where, String? select,
  }) {
    final options = Options(headers: {'Prefer': 'return=representation'});
    final query = {if (select != null) 'select': select, ...?where};
    T parse(List<Object?> rows) =>
        PostgrestValue.single(rows, decode, what: 'party record');
    return where == null
        ? api.post<T>(
            endpoint, data: body, queryParameters: query,
            options: options, fromJsonList: parse,
          )
        : api.patch<T>(
            endpoint, data: body, queryParameters: query,
            options: options, fromJsonList: parse,
          );
  }

  Future<ApiResult<PartyIdentity>> saveParty(PartyDraft draft, int? id) =>
      _write(
        PartiesEndpoints.parties, PartyMapping.partyBody(draft),
        PartyMapping.party,
        where: id == null ? null : {'id': 'eq.$id'},
        select: PartyQueries.partyFields,
      );

  Future<ApiResult<PartyRole>> saveRole(
    PartyRoleDraft draft, int partyId, int? id,
  ) => _write(
    PartiesEndpoints.role(draft.kind),
    {
      ...PartyMapping.roleBody(draft),
      if (id == null) 'party_id': partyId,
    },
    (json) => PartyMapping.role(draft.kind, json),
    where: id == null ? null : {
      'id': 'eq.$id', 'party_id': 'eq.$partyId',
    },
    select: PartyQueries.roleFields(draft.kind),
  );

  Future<ApiResult<PartyRole>> setActive(
    PartyKind kind, int id, bool active,
  ) => _write(
    PartiesEndpoints.role(kind), {'is_active': active},
    (json) => PartyMapping.role(kind, json),
    where: {'id': 'eq.$id'},
    select: PartyQueries.roleFields(kind),
  );

  Future<ApiResult<PaginatedResult<CustomerAddress>>> addressById(
    int customerId, int addressId,
  ) => _page(
    PartiesEndpoints.addresses, PartyMapping.address,
    {
      'select': PartyQueries.addressFields,
      'customer_id': 'eq.$customerId',
      'id': 'eq.$addressId',
      'order': 'id.asc',
    },
    1, 1,
  );

  Future<ApiResult<PaginatedResult<PartyReference>>> invoiceById(
    int supplierId, int invoiceId,
  ) => _page(
    PartiesEndpoints.invoices, PartyMapping.invoice,
    {
      'select': PartyQueries.invoiceFields,
      'supplier_id': 'eq.$supplierId',
      'id': 'eq.$invoiceId',
    },
    1, 1,
  );

  Future<ApiResult<List<CustomerAddress>>> clearOtherDefaults(
    int customerId, int? keepId,
  ) => api.patch<List<CustomerAddress>>(
    PartiesEndpoints.addresses,
    data: {'is_default': false},
    queryParameters: {
      'customer_id': 'eq.$customerId',
      'is_default': 'eq.true',
      if (keepId != null) 'id': 'neq.$keepId',
      'select': PartyQueries.addressFields,
    },
    options: Options(headers: {'Prefer': 'return=representation'}),
    fromJsonList: (rows) => [
      for (final row in rows)
        PartyMapping.address(row as Map<String, Object?>),
    ],
  );

  Future<ApiResult<CustomerAddress>> saveAddress(
    int customerId, CustomerAddressDraft draft, int? id,
  ) => _write(
    PartiesEndpoints.addresses,
    {
      ...PartyMapping.addressBody(draft),
      if (id == null) 'customer_id': customerId,
    },
    PartyMapping.address,
    where: id == null ? null : {
      'id': 'eq.$id', 'customer_id': 'eq.$customerId',
    },
    select: PartyQueries.addressFields,
  );

  Future<ApiResult<SupplierNote>> saveNote(
    int supplierId, SupplierNoteDraft draft, int? id,
  ) => _write(
    PartiesEndpoints.notes,
    {
      ...PartyMapping.noteBody(draft),
      if (id == null) 'supplier_id': supplierId,
    },
    PartyMapping.note,
    where: id == null ? null : {
      'id': 'eq.$id', 'supplier_id': 'eq.$supplierId',
    },
    select: PartyQueries.noteFields,
  );

  Future<ApiResult<SupplierNote>> setNoteStatus(
    int supplierId, int id, SupplierNoteStatus status,
  ) => _write(
    PartiesEndpoints.notes,
    PartyMapping.noteStatusBody(status, DateTime.now()),
    PartyMapping.note,
    where: {'id': 'eq.$id', 'supplier_id': 'eq.$supplierId'},
    select: PartyQueries.noteFields,
  );
}
