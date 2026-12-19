import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';

abstract interface class FinancialAccountsRepository {
  Future<Either<Failure, PaginatedResult<FinancialAccount>>> accounts(
    FinancialAccountQuery query,
  );
  Future<Either<Failure, List<FinancialAccountBalance>>> balances(
    List<int> accountIds,
  );
  Future<Either<Failure, PaginatedResult<FinancialSource>>> sources(
    FinancialAccountType type, String search, int page, List<int> branchIds,
  );
  Future<Either<Failure, PaginatedResult<FinancialReference>>> glAccounts(
    String search, int page,
  );
  Future<Either<Failure, FinancialAccount>> save(
    FinancialAccountDraft draft, {
    FinancialAccount? original,
  });
  Future<Either<Failure, FinancialAccount>> setActive(
    FinancialAccount account, bool active,
  );
}

