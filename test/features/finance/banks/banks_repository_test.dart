import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/banks/data/bank_mapping.dart';
import 'package:accounting_software/app/features/finance/banks/data/bank_queries.dart';
import 'package:accounting_software/app/features/finance/banks/data/banks_remote.dart';
import 'package:accounting_software/app/features/finance/banks/data/banks_repository_impl.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_failure_keys.dart';

class _Api extends Mock implements IApiClient {}

const _draft = BankAccountDraft(
  bankId: 1, currencyId: 2, branchId: 3, name: 'Current',
);
const _account = BankAccount(id: 9, draft: _draft, active: true);

class _Remote extends BanksRemote {
  _Remote() : super(_Api());
  int writes = 0;
  int lookups = 0;

  @override
  Future<ApiResult<BankAccount>> saveAccount(
    BankAccountDraft draft,
    BankAccount? original,
  ) async {
    writes++;
    return const ApiSuccess(_account);
  }

  @override
  Future<ApiResult<PaginatedResult<BankReference>>> references(
    BankReferenceKind kind,
    String search,
    int page, {
    List<int>? branchIds,
  }) async {
    lookups++;
    return ApiSuccess(PaginatedResult(
      items: const [], totalCount: 0, currentPage: page, totalPages: 0,
    ));
  }
}

void main() {
  test('bank name is required and optional codes are trimmed', () {
    expect(const BankDraft(name: ' ').isValid, isFalse);
    expect(BankMapping.bankBody(const BankDraft(name: 'Bank ', code: ' ')),
      {'name': 'Bank', 'code': null});
  });

  test('account scope is stable and search stays server-side', () {
    final filters = BankQueries.rows(
      const BankQuery(search: '%_', active: true),
      bankId: 7,
    );
    expect(filters['bank_id'], 'eq.7');
    expect(filters['is_active'], 'eq.true');
    expect(filters['order'], 'account_name.asc.nullslast,id.asc');
    expect(filters['or'], contains(r'\%'));
    expect(filters['or'], contains(r'\_'));
    expect(BankQueries.accountScope(_account), {
      'id': 'eq.9', 'bank_id': 'eq.1',
      'currency_id': 'eq.2', 'branch_id': 'eq.3',
    });
  });

  test('bank account currency filter and sort stay server-side', () {
    final query = BankQuery(
      currencyId: 12,
      sort: const SortCriteria.single(BankSort.currency),
    );
    final filters = BankQueries.rows(query, bankId: 7);

    expect(filters['bank_id'], 'eq.7');
    expect(filters['currency_id'], 'eq.12');
    expect(filters['order'], 'currency.code.asc.nullslast,id.asc');
  });

  test('clearing account filters resets currency and status query', () {
    final query = const BankQuery(
      search: 'USD',
      active: true,
      currencyId: 12,
    ).cleared();

    expect(query.search, isEmpty);
    expect(query.active, isNull);
    expect(query.currencyId, isNull);
    expect(query.hasActiveFilters, isFalse);
  });

  test('account edit does not send source or status fields', () {
    expect(BankMapping.accountBody(_draft, create: false), {
      'account_name': 'Current', 'account_number': null,
    });
    expect(BankMapping.accountBody(_draft, create: true)['currency_id'], 2);
  });

  test('repository rejects mutation of source, bank and branch', () async {
    final remote = _Remote();
    final repository = BanksRepositoryImpl(remote);
    final result = await repository.saveAccount(
      const BankAccountDraft(bankId: 1, currencyId: 4, name: 'Current'),
      original: _account,
    );
    expect(result.fold((failure) => failure.messageKey, (_) => null),
      BanksFailureKeys.immutableSource);
    expect(remote.writes, 0);
    expect((await repository.saveAccount(_draft, original: _account)).isRight(),
      isTrue);
    expect(remote.writes, 1);
  });

  test('branch lookup fails closed and empty scope makes no request', () async {
    final remote = _Remote();
    final repository = BanksRepositoryImpl(remote);
    final denied = await repository.references(BankReferenceKind.branch, '', 1);
    expect(denied.fold((failure) => failure, (_) => null),
      isA<PermissionFailure>());
    final empty = await repository.references(
      BankReferenceKind.branch, '', 1, branchIds: [],
    );
    expect(empty.isRight(), isTrue);
    expect(remote.lookups, 0);
  });
}
