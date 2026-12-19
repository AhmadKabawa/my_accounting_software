import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';

abstract interface class PricingRulesRepository {
  Future<Either<Failure, List<PricingRule>>> list({int? productId});
  Future<Either<Failure, PricingRule>> get(int id);
  Future<Either<Failure, PricingRule>> save(PricingRuleDraft draft);
  Future<Either<Failure, PricingRule>> setStatus(int id, String status);
  Future<Either<Failure, Unit>> delete(int id);
}
