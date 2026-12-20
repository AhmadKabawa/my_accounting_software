import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';

abstract interface class FinanceMasterRepository {
  Future<Either<Failure,PaginatedResult<FinanceMasterRow>>> page(FinanceMasterQuery q);
  Future<Either<Failure,List<FinanceGlAccount>>> glAccounts();
  Future<Either<Failure,FinanceMasterRow>> save(FinanceMasterDraft d,{FinanceMasterRow? original});
  Future<Either<Failure,FinanceMasterRow>> setActive(FinanceMasterRow row,bool active);
  Future<Either<Failure,List<FinanceMasterRow>>> paymentReasons({required String appliesTo,String? paymentType});
}
