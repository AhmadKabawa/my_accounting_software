import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/cashboxes/data/cashbox_mapping.dart';
import 'package:accounting_software/app/features/finance/cashboxes/data/cashbox_queries.dart';
import 'package:accounting_software/app/features/finance/cashboxes/data/cashboxes_remote.dart';
import 'package:accounting_software/app/features/finance/cashboxes/data/cashboxes_repository_impl.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_failure_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';

class _Api extends Mock implements IApiClient {}
class _Access extends Mock implements AccessRepository {}
class _Repository extends Mock implements CashboxesRepository {}

const _draft = CashboxDraft(branchId: 3, name: 'Cash', code: 'C');
const _cashbox = Cashbox(id: 9, draft: _draft, active: true);
const _currency = CashboxCurrency(
  id: 1, cashboxId: 9, currencyId: 4, active: true,
);

class _Remote extends CashboxesRemote {
  _Remote() : super(_Api());
  int writes = 0;
  @override
  Future<ApiResult<Cashbox>> save(
    CashboxDraft draft,
    Cashbox? original,
  ) async {
    writes++;
    return const ApiSuccess(_cashbox);
  }
}

void main() {
  test('cashbox branch, name and code are required', () {
    expect(const CashboxDraft(branchId: 0, name: 'X', code: 'C').isValid,
      isFalse);
    expect(const CashboxDraft(branchId: 1, name: 'X', code: ' ').isValid,
      isFalse);
    expect(_draft.isValid, isTrue);
    expect(CashboxMapping.body(_draft, create: false),
      {'name': 'Cash', 'code': 'C'});
    expect(CashboxMapping.body(_draft, create: true)['branch_id'], 3);
  });

  test('currencies are scoped to one cashbox; search and order use server', () {
    final q = CashboxQueries.rows(
      const CashboxQuery(search: '%_', active: false), cashboxId: 9,
    );
    expect(q['cashbox_id'], 'eq.9');
    expect(q['is_active'], 'eq.false');
    expect(q['currency.or'], contains(r'\%'));
    expect(q['order'], 'currency(name).asc.nullslast,id.asc');
    expect(CashboxQueries.currencyScope(_currency), {
      'id': 'eq.1', 'cashbox_id': 'eq.9', 'currency_id': 'eq.4',
    });
  });

  test('branch cannot be changed after cashbox creation', () async {
    final remote = _Remote();
    final repo = CashboxesRepositoryImpl(remote);
    final result = await repo.save(
      const CashboxDraft(branchId: 4, name: 'Cash', code: 'C'),
      original: _cashbox,
    );
    expect(result.fold((failure) => failure.messageKey, (_) => null),
      CashboxesFailureKeys.immutableBranch);
    expect(remote.writes, 0);
  });

  test('cashbox and currencies refuse writes outside operating branch',
      () async {
    final accessRepo = _Access();
    when(accessRepo.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(
        userId: 'u', username: 'u', email: null, isSuperAdmin: false,
        roles: [], permissions: {Permissions.pos.manage},
        branches: const [
          AccessBranch(id: 3, code: 'A', name: 'A',
            canView: true, canOperate: false),
          AccessBranch(id: 4, code: 'B', name: 'B',
            canView: true, canOperate: true),
        ],
        warehouses: [], posTerminals: [],
      ),
    ));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepo));
    final grants = CashboxAccess(access);
    final repository = _Repository();
    final list = CashboxesListCubit(repository, grants, FlashMessages());
    await list.load();
    expect(list.state.failure, isA<PermissionFailure>());
    await access.load();
    expect(grants.canManage, isTrue);
    expect(grants.operatingBranchIds, [4]);
    final denied = await list.save(_draft);
    expect(denied.fold((failure) => failure, (_) => null),
      isA<PermissionFailure>());
    final currencies = CashboxCurrenciesCubit(
      repository, grants, FlashMessages(), _cashbox,
    );
    final add = await currencies.add(4);
    expect(add.fold((failure) => failure, (_) => null),
      isA<PermissionFailure>());
    final toggle = await currencies.toggle(_currency);
    expect(toggle.fold((failure) => failure, (_) => null),
      isA<PermissionFailure>());
    verifyZeroInteractions(repository);
    await currencies.close();
    await list.close();
    await access.close();
  });
}
