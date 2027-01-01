import 'dart:convert';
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

  Future<ApiResult<String>> suggestCode(PartyKind kind) => api.post<String>(
    const AppEndpoint('/rest/v1/rpc/suggest_party_role_code'),
    data: {'p_kind': kind == PartyKind.customer ? 'CUSTOMER' : 'SUPPLIER'},
  );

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

  Future<ApiResult<PartySaveReceipt>> savePartyRole(PartySaveRequest request) =>
      _saveAtomic(
        kind: request.role.kind,
        partyId: request.partyId,
        roleId: request.roleId,
        party: request.party == null ? null : {
          ...PartyMapping.partyBody(request.party!),
          if (request.expectedPartyUpdatedAt != null)
            'expected_updated_at': request.expectedPartyUpdatedAt,
        },
        roleData: {
          ...PartyMapping.roleBody(request.role),
          if (request.expectedRoleUpdatedAt != null)
            'expected_updated_at': request.expectedRoleUpdatedAt,
        },
        exactCredit: request.role.creditLimit?.toPlainString(),
        addresses: request.addresses.isEmpty ? null : [
          for (final address in request.addresses) PartyMapping.addressBody(address),
        ],
      );

  Future<ApiResult<PartySaveReceipt>> saveAddressAtomic(
    PartyRole role, CustomerAddressDraft draft, int? id,
  ) => _saveAtomic(
    kind: PartyKind.customer, partyId: role.partyId, roleId: role.id,
    roleData: {
      if (role.updatedAt != null) 'expected_updated_at': role.updatedAt,
    },
    addresses: [{...PartyMapping.addressBody(draft), if (id != null) 'id': id}],
  );

  Future<ApiResult<PartySaveReceipt>> _saveAtomic({
    required PartyKind kind, int? partyId, int? roleId,
    Map<String, Object?>? party, required Map<String, Object?> roleData,
    String? exactCredit, List<Map<String, Object?>>? addresses,
  }) {
    // The RPC requires a JSON NUMBER. Keep the exact decimal, never a double.
    final fields = Map<String, Object?>.of(roleData);
    if (exactCredit != null) fields.remove('credit_limit');
    final encoded = jsonEncode(fields);
    final roleJson = exactCredit == null ? encoded :
        '${encoded.substring(0, encoded.length - 1)},"credit_limit":$exactCredit}';
    final envelope = jsonEncode({
      'p_party_id': partyId, 'p_party': party,
      'p_role': kind.name.toUpperCase(), 'p_role_id': roleId,
      'p_addresses': addresses,
    });
    final body = '${envelope.substring(0, envelope.length - 1)},"p_role_data":$roleJson}';
    return api.post<PartySaveReceipt>(
      PartiesEndpoints.savePartyRole, data: body,
      options: Options(contentType: Headers.jsonContentType),
      fromJson: PartySaveReceipt.fromJson,
    );
  }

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

class PartySaveReceipt {
  const PartySaveReceipt(this.roleId, this.addresses);
  final int roleId;
  final List<CustomerAddress> addresses;

  factory PartySaveReceipt.fromJson(Map<String, Object?> json) {
    final id = json['role_id'] as int;
    return PartySaveReceipt(id, [
      for (final row in (json['addresses'] as List<Object?>? ?? []))
        PartyMapping.address({...row as Map<String, Object?>, 'customer_id': id}),
    ]);
  }
}
