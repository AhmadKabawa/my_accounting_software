import 'package:dartz/dartz.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';

class ExpenseApiFake extends Mock implements IApiClient {}

class _Access extends Mock implements AccessRepository {}

Future<AccessCubit> expenseAccess({
  bool write = true,
  String? role,
  String userId = 'u',
}) async {
  final repository = _Access();
  when(repository.getMyAccess).thenAnswer(
    (_) async => Right(
      AccessSnapshot(
        userId: userId,
        username: 'test',
        email: null,
        isSuperAdmin: false,
        roles: [if (role != null) AccessRole(code: role, name: role)],
        permissions: {
          const Permission('finance.view'),
          if (write) const Permission('finance.expenses'),
        },
        branches: [
          AccessBranch(
            id: 4,
            code: 'A',
            name: 'Branch A',
            canView: true,
            canOperate: write,
          ),
        ],
        warehouses: const [],
        posTerminals: const [],
      ),
    ),
  );
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repository));
  await access.load();
  return access;
}

const expenseCurrency = ExpenseCurrency(2, 'SYP', 2);
final expenseMoney = Money.parse('123456789012.1234', 2);
const expenseQuote = ExpenseQuote(
  baseCurrencyId: 1,
  quote: '15000',
  multiplier: '0.00006667',
);
final sampleDraft = ExpenseDraft(
  branchId: 4,
  categoryId: 1,
  accountId: 2,
  amount: expenseMoney,
  date: DateTime(2026, 12, 25),
  rate: expenseQuote,
);

Expense sampleExpense({String status = 'DRAFT'}) => Expense(
  id: 8,
  branchId: 4,
  categoryId: 1,
  accountId: 2,
  money: expenseMoney,
  currency: expenseCurrency,
  date: DateTime(2026, 12, 25),
  status: status,
  category: 'Long expense category name for a very large transaction',
  account: 'Long financial account name for operating expenses',
  payee: 'Long payee name for a business organization',
);

class ExpensesFake extends ExpensesRepository {
  ExpensesFake() : super(ExpenseApiFake());
  int inserts = 0, updates = 0, posts = 0, attaches = 0;
  bool failPost = true, failAttach = false, posted = false;
  @override
  Future<Either<Failure, ExpenseLookups>> lookups(
    int branch, {
    required bool readParties,
  }) async => const Right(
    ExpenseLookups(
      [ExpenseOption(1, 'Expense category')],
      [ExpenseOption(2, 'Branch cash', currencyId: 2)],
      [],
      [ExpenseCurrency(1, 'USD', 2), expenseCurrency],
    ),
  );
  @override
  Future<Either<Failure, PaginatedResult<Expense>>> list(
    int branch,
    ExpenseQuery query,
  ) async => Right(
    PaginatedResult(
      items: [sampleExpense()],
      totalCount: 1,
      currentPage: query.page,
      totalPages: 1,
    ),
  );
  @override
  Future<Either<Failure, Expense>> detail(int branch, int id) async =>
      Right(sampleExpense(status: posted ? 'POSTED' : 'DRAFT'));
  @override
  Future<Either<Failure, int>> saveDraft(ExpenseDraft draft, {int? id}) async {
    if (id == null) {
      inserts++;
    } else {
      updates++;
    }
    return const Right(8);
  }

  @override
  Future<Either<Failure, Unit>> post(int id) async {
    posts++;
    if (failPost) return const Left(ServerFailure());
    posted = true;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> attach(int id, String path) async {
    attaches++;
    return failAttach ? const Left(ServerFailure()) : const Right(unit);
  }

  @override
  Future<Either<Failure, ExpenseQuote>> quote(
    int branch,
    int currency,
    DateTime date,
  ) async => const Right(expenseQuote);
}
