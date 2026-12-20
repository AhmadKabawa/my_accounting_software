import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_accounts_repository.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_access.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_stats_cubit.dart';

class _Repository extends Mock implements FinancialAccountsRepository {}
class _Access extends Mock implements AccessRepository {}

void main() {
  late _Repository repository;
  late AccessCubit access;

  setUp(() async {
    registerFallbackValue(const FinancialAccountQuery());
    repository = _Repository();
    final accessRepository = _Access();
    when(accessRepository.getMyAccess).thenAnswer((_) async => Right(
      AccessSnapshot(
        userId: 'u', username: 'u', email: null, isSuperAdmin: false,
        roles: [], permissions: {Permissions.finance.view},
        branches: const [
          AccessBranch(
            id: 5, code: 'B5', name: 'Branch 5',
            canView: true, canOperate: false,
          ),
        ],
        warehouses: [], posTerminals: [],
      ),
    ));
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepository));
    await access.load();
  });

  tearDown(() => access.close());

  test('status and account-type cards use independent server totals', () async {
    final queries = <FinancialAccountQuery>[];
    when(() => repository.accounts(any())).thenAnswer((invocation) async {
      final query =
          invocation.positionalArguments.single as FinancialAccountQuery;
      queries.add(query);
      final count = query.active == true ? 6
          : query.active == false ? 4
          : query.type == FinancialAccountType.cash ? 7
          : query.type == FinancialAccountType.bank ? 3 : 10;
      return Right(PaginatedResult<FinancialAccount>(
        items: const [], totalCount: count, currentPage: 1, totalPages: 1,
      ));
    });
    final cubit = FinancialAccountStatsCubit(
      repository, FinancialAccountAccess(access),
    );
    await cubit.load(const FinancialAccountQuery());
    expect(cubit.state.total, 10);
    expect(cubit.state.active, 6);
    expect(cubit.state.inactive, 4);
    expect(cubit.state.cash, 7);
    expect(cubit.state.bank, 3);
    expect(queries, hasLength(5));
    expect(queries.every((query) => query.pageSize == 1), isTrue);
    await cubit.close();
  });
}
