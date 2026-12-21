import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/balances/data/balance_mapping.dart';
import 'package:accounting_software/app/features/finance/balances/data/balance_queries.dart';
import 'package:accounting_software/app/features/finance/balances/data/balances_remote.dart';
import 'package:accounting_software/app/features/finance/balances/data/balances_repository_impl.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';

class _Api extends Mock implements IApiClient {}

AccessSnapshot snapshot({bool admin = false}) => AccessSnapshot(
  userId: 'test', username: 'test', email: null, isSuperAdmin: admin,
  roles: [], permissions: {Permissions.finance.view},
  branches: const [
    AccessBranch(id: 1, code: 'A', name: 'A', canView: true, canOperate: false),
    AccessBranch(id: 2, code: 'B', name: 'B', canView: false, canOperate: false),
  ],
  warehouses: [], posTerminals: [],
);

BalanceRow _row(int id, int currency, {int? branch = 1}) =>
    BalanceMapping.row({
      'party_id': id, 'party_name': 'Party $id', 'party_type': 'PERSON',
      'currency_id': currency, 'currency_code': 'C$currency',
      'branch_id': branch, 'total_debit': '1234567890123456.1234',
      'total_credit': '1.0000', 'balance': '1234567890123455.1234',
      'last_entry_date': '2026-12-19',
    }, BalanceTab.customers);

class _Remote extends BalancesRemote {
  _Remote() : super(_Api());
  final queries = <BalanceQuery>[];
  int membershipCalls = 0;
  bool Function()? afterRead;
  @override
  Future<ApiResult<PaginatedResult<BalanceRow>>> read(BalanceQuery query) async {
    queries.add(query);
    afterRead?.call();
    final rows = query.page == 1 ? [_row(1, 1), _row(2, 1)]
        : [_row(1, 2), _row(3, 1)];
    return ApiSuccess(PaginatedResult(items: rows, totalCount: 4,
      currentPage: query.page, totalPages: 2));
  }
  @override
  Future<ApiResult<PaginatedResult<int>>> roleIds(
    BalanceTab tab, Set<int> ids, int page,
  ) async {
    membershipCalls++;
    final rows = ids.where((id) => tab == BalanceTab.customers ? id == 1 : id != 1).toList();
    return ApiSuccess(PaginatedResult(items: rows, totalCount: rows.length,
      currentPage: page, totalPages: 1));
  }
}

void main() {
  test('restricted, missing and unauthorized scope never call backend', () async {
    final remote = _Remote();
    final repo = BalancesRepositoryImpl(remote);
    for (final scope in [const BalanceScope(null), BalanceScope(snapshot())]) {
      final result = await repo.read(const BalanceQuery(), scope);
      expect(result.fold((f) => f, (_) => null), isA<PermissionFailure>());
    }
    final result = await repo.read(const BalanceQuery(branchId: 2),
      BalanceScope(snapshot(admin: true)));
    expect(result.isLeft(), isTrue);
    expect(remote.queries, isEmpty);
  });

  test('scope loss during branch read stops before membership request', () async {
    final remote = _Remote();
    var current = true;
    remote.afterRead = () => current = false;
    final result = await BalancesRepositoryImpl(remote).read(
      const BalanceQuery(branchId: 1),
      BalanceScope(snapshot(admin: true), isCurrent: () => current));
    expect(result.isLeft(), isTrue);
    expect(remote.membershipCalls, 0);
  });

  test('branch filter uses source scope and role membership across pages', () async {
    final remote = _Remote();
    final repo = BalancesRepositoryImpl(remote);
    final result = await repo.read(const BalanceQuery(branchId: 1, pageSize: 1, page: 2),
      BalanceScope(snapshot(admin: true)));
    final page = result.fold((_) => throw StateError('read failed'), (p) => p);
    expect(page.items.single.currencyId, 2);
    expect(page.items.single.id, 1);
    expect(page.totalCount, 2);
    expect(page.totalPages, 2);
    expect(remote.queries.every((query) => query.branchId == 1), isTrue);
    expect(remote.membershipCalls, 2);
    expect(page.items.single.net!.toPlainString(), '1234567890123455.1234');
  });

  test('server query differentiates roles, currencies and branch projections', () {
    final customer = BalanceQueries.rows(const BalanceQuery(currencyId: 7));
    expect(customer['is_customer'], 'eq.true');
    expect(customer['currency_id'], 'eq.7');
    final supplier = BalanceQueries.rows(const BalanceQuery(tab: BalanceTab.suppliers));
    expect(supplier['is_supplier'], 'eq.true');
    final branch = BalanceQueries.rows(const BalanceQuery(branchId: 0));
    expect(branch['branch_id'], 'is.null');
    expect(branch['select'], contains('branch_id'));
    expect(branch.containsKey('is_customer'), isFalse);
    final account = BalanceQueries.rows(const BalanceQuery(tab: BalanceTab.accounts, branchId: 1));
    expect(account['branch_id'], 'eq.1');
    expect(account['select'], contains('total_in:total_in::text,total_out:total_out::text'));
    expect(account['order'], contains('financial_account_id.asc'));
  });

  test('missing amount is not fabricated; explicit zero is preserved', () {
    final account = BalanceMapping.row({
      'financial_account_id': 9, 'name': 'Account', 'type': 'BANK',
      'currency_id': 1, 'currency_code': 'USD', 'balance': '0',
      'total_in': null, 'total_out': '0', 'is_active': true,
    }, BalanceTab.accounts);
    expect(account.incoming, isNull);
    expect(account.outgoing!.isZero, isTrue);
    expect(account.net!.isZero, isTrue);
    expect(_row(1, 1).identity, isNot(_row(1, 2).identity));
  });
}
