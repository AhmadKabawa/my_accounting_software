import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';

class PaymentReasonPicker{
 const PaymentReasonPicker(this.repository);final FinanceMasterRepository repository;
 Future<Either<Failure,List<FinanceMasterRow>>> load({required String appliesTo,String? paymentType})=>repository.paymentReasons(appliesTo:appliesTo,paymentType:paymentType);
}
