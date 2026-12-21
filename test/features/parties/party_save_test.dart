import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/parties/data/parties_endpoints.dart';
import 'package:accounting_software/app/features/parties/data/parties_remote.dart';
import 'package:accounting_software/app/features/parties/data/parties_repository_impl.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';

class _Api extends Mock implements IApiClient {}

const _partyDraft = PartyDraft(type: PartyType.person, name: 'A');
const _roleDraft = PartyRoleDraft(kind: PartyKind.supplier);
const _role = PartyRole(id: 8, partyId: 7, draft: _roleDraft, active: true);
const _request = PartySaveRequest(party: _partyDraft, role: _roleDraft);

class _Remote extends PartiesRemote {
  _Remote() : super(_Api());
  int writes = 0, reads = 0;
  ApiException? error;
  bool failRead = false;

  @override
  Future<ApiResult<PartySaveReceipt>> savePartyRole(PartySaveRequest request) async {
    writes++;
    return error == null
        ? const ApiSuccess(PartySaveReceipt(8, []))
        : ApiFailure(error!);
  }

  @override
  Future<ApiResult<PaginatedResult<PartyRole>>> roles(
    PartyKind kind, PartyQuery query, {int? id, int? partyId}
  ) async {
    reads++;
    expect(id, 8);
    if (failRead) return ApiFailure(ApiException.timeout());
    return const ApiSuccess(PaginatedResult(
      items: [_role], totalCount: 1, totalPages: 1, currentPage: 1,
    ));
  }
}

void main() {
  test('one atomic write then read committed role', () async {
    final remote = _Remote();
    final result = await PartiesRepositoryImpl(remote).save(_request);
    expect(result.isRight(), isTrue);
    expect(remote.writes, 1);
    expect(remote.reads, 1);
  });

  test('business error rolls back; no fallback write or read', () async {
    final remote = _Remote()..error = ApiException.erp(errorCode: 'ERP22');
    final result = await PartiesRepositoryImpl(remote).save(_request);
    expect(result.isLeft(), isTrue);
    expect(result.fold((f) => f, (_) => null),
        isNot(isA<PartySaveVerificationFailure>()));
    expect(remote.writes, 1);
    expect(remote.reads, 0);
  });

  test('timeout or failed post-commit read requires verification, not retry', () async {
    for (final remote in [
      _Remote()..error = ApiException.timeout(),
      _Remote()..failRead = true,
    ]) {
      final result = await PartiesRepositoryImpl(remote).save(_request);
      final failure = result.fold((f) => f, (_) => null);
      expect(failure, isA<PartySaveVerificationFailure>());
      expect((failure as PartySaveVerificationFailure).committedRoleId,
          remote.failRead ? 8 : null);
      expect(remote.writes, 1);
    }
  });

  test('RPC sends exact JSON numeric limit, raw versions and addresses', () async {
    final api = _Api();
    String? body;
    when(() => api.post<PartySaveReceipt>(
      PartiesEndpoints.savePartyRole, data: any(named: 'data'),
      options: any(named: 'options'), fromJson: any(named: 'fromJson'),
    )).thenAnswer((invocation) async {
      body = invocation.namedArguments[#data] as String;
      return const ApiSuccess(PartySaveReceipt(8, []));
    });
    final remote = PartiesRemote(api);
    const version = '2026-12-19T13:40:00.123456+00:00';
    await remote.savePartyRole(PartySaveRequest(
      partyId: 7, roleId: 8, party: _partyDraft,
      expectedPartyUpdatedAt: version, expectedRoleUpdatedAt: version,
      role: PartyRoleDraft(kind: PartyKind.customer,
        creditLimit: Money.parse('1234567890123456.1234', 3)),
      addresses: const [CustomerAddressDraft(address: 'X', isDefault: true)],
    ));
    final payload = jsonDecode(body!) as Map<String, dynamic>;
    expect(body, contains('"credit_limit":1234567890123456.1234'));
    expect(payload['p_party']['expected_updated_at'], version);
    expect(payload['p_role_data']['expected_updated_at'], version);
    expect(payload['p_addresses'][0]['address'], 'X');
    await remote.savePartyRole(const PartySaveRequest(partyId: 7, role: _roleDraft));
    final supplier = jsonDecode(body!) as Map<String, dynamic>;
    expect(supplier['p_party'], isNull);
    expect(supplier['p_addresses'], isNull);
    expect(supplier['p_role_data'], isNot(contains('default_price_list_id')));
  });
}
