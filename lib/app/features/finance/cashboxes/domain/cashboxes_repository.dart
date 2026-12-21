import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';

abstract interface class CashboxesRepository {
  Future<Either<Failure, Cashbox?>> byId(int id);
  Future<Either<Failure, PaginatedResult<Cashbox>>> cashboxes(
    CashboxQuery query,
  );
  Future<Either<Failure, PaginatedResult<CashboxCurrency>>> currencies(
    int cashboxId,
    CashboxQuery query,
  );
  Future<Either<Failure, Cashbox>> save(
    CashboxDraft draft, {
    Cashbox? original,
  });
  Future<Either<Failure, Cashbox>> setActive(Cashbox row, bool active);
  Future<Either<Failure, CashboxCurrency>> addCurrency(
    int cashboxId,
    int currencyId,
  );
  Future<Either<Failure, CashboxCurrency>> setCurrencyActive(
    CashboxCurrency account,
    bool active,
  );
  Future<Either<Failure, PaginatedResult<CashboxReference>>> references(
    CashboxReferenceKind kind,
    String search,
    int page, {
    List<int>? branchIds,
  });
}

