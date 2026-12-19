import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/data/financial_account_mapping.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/data/financial_account_queries.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/data/financial_accounts_remote.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/data/financial_accounts_repository_impl.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_accounts_failure_keys.dart';

class _Api extends Mock implements IApiClient {}
const _source = FinancialSource(
  id: 1, type: FinancialAccountType.cash, name: 'Till',
  currencyId: 2, branchId: 3,
);
const _draft = FinancialAccountDraft(name: 'Till USD', source: _source);
const _row = FinancialAccount(id: 7, draft: _draft, active: true);

PaginatedResult<T> _page<T>(List<T> items) => PaginatedResult(
  items: items, totalCount: items.length, currentPage: 1, totalPages: 1,
);

class _Remote extends FinancialAccountsRemote {
  _Remote() : super(_Api());
  FinancialSource source = _source;
  int writes = 0;
  bool validGl = true;

  @override
  Future<ApiResult<PaginatedResult<FinancialSource>>> sources(
    FinancialAccountType type, String search, int page, List<int>? branchIds, {
    int? id,
  }) async => ApiSuccess(_page([source]));

  @override
  Future<ApiResult<PaginatedResult<FinancialReference>>> glAccounts(
    String search, int page, {int? id}
  ) async => ApiSuccess(_page(validGl
      ? [const FinancialReference(id: 4, name: 'GL')]
      : <FinancialReference>[]));

  @override
  Future<ApiResult<FinancialAccount>> save(
    FinancialAccountDraft draft, FinancialAccount? original,
  ) async {
    writes++;
    return const ApiSuccess(_row);
  }
}

void main() {
  test('exactly one source and derived branch/currency sent at creation', () {
    final body = FinancialAccountMapping.body(_draft, create: true);
    expect(body['cashbox_account_id'], 1);
    expect(body['bank_account_id'], isNull);
    expect(body['currency_id'], 2);
    expect(body['branch_id'], 3);
    expect(FinancialAccountMapping.body(_draft, create: false), {
      'name': 'Till USD', 'gl_account_id': null,
    });
    expect(const FinancialSource(
      id: 1, type: FinancialAccountType.cash, name: 'Till', currencyId: 1,
    ).isValid, isFalse);
  });

  test('server balance retains exact decimal values', () {
    final row = FinancialAccountMapping.balance({
      'financial_account_id': 7, 'currency_id': 2, 'currency_code': 'USD',
      'balance': '1234567890123456.1234',
      'total_in': '1234567890123456.1234', 'total_out': '0',
    });
    expect(row.balance.toPlainString(), '1234567890123456.1234');
    expect(row.balance.currencyId, 2);
  });

  test('source and GL lookup query uses active and postable filters', () {
    final gl = FinancialAccountQueries.glAccounts('%_');
    expect(gl['is_active'], 'eq.true');
    expect(gl['is_postable'], 'eq.true');
    expect(gl['or'], contains(r'\%'));
    final cash = FinancialAccountQueries.sources(
      FinancialAccountType.cash, '', [3],
    );
    expect(cash['cashbox.branch_id'], 'in.(3)');
    final bank = FinancialAccountQueries.sources(
      FinancialAccountType.bank, '', [],
    );
    expect(bank['branch_id'], 'is.null');
  });

  test('changed source is rejected before write', () async {
    final remote = _Remote()
      ..source = const FinancialSource(
        id: 1, type: FinancialAccountType.cash, name: 'Till',
        currencyId: 99, branchId: 3,
      );
    final repository = FinancialAccountsRepositoryImpl(remote);
    final result = await repository.save(_draft);
    expect(result.fold((failure) => failure.messageKey, (_) => null),
      FinancialAccountsFailureKeys.changedSource);
    expect(remote.writes, 0);
    remote.source = _source;
    expect((await repository.save(_draft)).isRight(), isTrue);
    expect(remote.writes, 1);
  });

  test('missing postable GL reference prevents write', () async {
    final remote = _Remote()..validGl = false;
    final repository = FinancialAccountsRepositoryImpl(remote);
    final result = await repository.save(const FinancialAccountDraft(
      name: 'Till USD', source: _source, glAccountId: 4,
    ));
    expect(result.fold((failure) => failure.messageKey, (_) => null),
      FinancialAccountsFailureKeys.invalidGl);
    expect(remote.writes, 0);
  });
}
