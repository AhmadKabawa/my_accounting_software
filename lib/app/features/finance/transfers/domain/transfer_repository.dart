import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_draft.dart';

abstract interface class TransferRepository {
  Future<Either<Failure, PaginatedResult<MoneyTransfer>>> list(TransferQuery query);
  Future<Either<Failure, MoneyTransfer>> detail(int id);
  Future<Either<Failure, MoneyTransfer?>> reversal(int originalId);
  Future<Either<Failure, PaginatedResult<TransferAccount>>> accounts(
    String search, int page, {
    bool activeOnly = true,
    bool readBalances = false,
  });
  Future<Either<Failure, MoneyTransfer>> saveDraft(TransferDraft draft, {MoneyTransfer? original});
  Future<Either<Failure, TransferPostReceipt>> post(int id, {required bool Function() canContinue});
  Future<Either<Failure, int>> reverse(
    int id,
    String reason, {
    required bool Function() canContinue,
  });
}

abstract interface class TransferCancellation {
  Future<Either<Failure, int>> cancelDraft(MoneyTransfer draft);
}

abstract interface class TransferRecovery {
  Future<Either<Failure, TransferDraft?>> pendingTransfer();
}
