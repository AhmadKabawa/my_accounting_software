import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/parties/data/parties_remote.dart';
import 'package:accounting_software/app/features/parties/data/parties_repository_impl.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';

class _Api extends Mock implements IApiClient {}

PaginatedResult<T> _page<T>(List<T> rows) => PaginatedResult(
  items: rows, totalCount: rows.length, currentPage: 1, totalPages: 1,
);

const _partyDraft = PartyDraft(type: PartyType.person, name: 'A');
const _roleDraft = PartyRoleDraft(kind: PartyKind.supplier);
const _party = PartyIdentity(id: 7, draft: _partyDraft, active: true);
const _role = PartyRole(
  id: 8, partyId: 7, draft: _roleDraft, active: true, party: _party,
);

class _Remote extends PartiesRemote {
  _Remote() : super(_Api());
  int partyWrites = 0;
  int roleWrites = 0;
  bool failRole = true;
  bool roleExists = false;

  @override
  Future<ApiResult<PartyIdentity>> saveParty(
    PartyDraft draft, int? id,
  ) async {
    partyWrites++;
    return const ApiSuccess(_party);
  }

  @override
  Future<ApiResult<PartyRole>> saveRole(
    PartyRoleDraft draft, int partyId, int? id,
  ) async {
    expect(partyId, 7);
    roleWrites++;
    if (failRole) return ApiFailure(ApiException.conflict());
    roleExists = true;
    return const ApiSuccess(_role);
  }

  @override
  Future<ApiResult<PaginatedResult<PartyRole>>> roles(
    PartyKind kind, PartyQuery query, {int? id, int? partyId},
  ) async => ApiSuccess(_page(roleExists ? [_role] : <PartyRole>[]));

  @override
  Future<ApiResult<PaginatedResult<PartyIdentity>>> parties(
    String search, int page, {int? id},
  ) async => ApiSuccess(_page([_party]));
}

void main() {
  test('partial save reloads identity; retry reuses the same ID', () async {
    final remote = _Remote();
    final repository = PartiesRepositoryImpl(remote);
    final result = await repository.save(const PartySaveRequest(
      party: _partyDraft, role: _roleDraft,
    ));
    final failure = result.fold((error) => error, (_) => null);
    expect(failure, isA<PartyPartialFailure>());
    final partial = failure as PartyPartialFailure;
    expect(partial.partyId, 7);
    expect(partial.serverParty, _party);
    expect(remote.partyWrites, 1);
    remote.failRole = false;
    final retry = await repository.save(PartySaveRequest(
      partyId: partial.partyId, role: _roleDraft,
    ));
    expect(retry.isRight(), isTrue);
    expect(remote.partyWrites, 1);
    expect(remote.roleWrites, 2);
  });

  test('existing role prevents duplicate or unrelated party update', () async {
    final remote = _Remote()..roleExists = true;
    final repository = PartiesRepositoryImpl(remote);
    final result = await repository.save(const PartySaveRequest(
      partyId: 7, party: _partyDraft, role: _roleDraft,
    ));
    expect(result.isLeft(), isTrue);
    expect(remote.partyWrites, 0);
    expect(remote.roleWrites, 0);
  });
}
