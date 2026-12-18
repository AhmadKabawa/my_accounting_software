import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rules_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/pricing_rules_remote_data_source.dart';

class PricingRulesRepositoryImpl
    with RepositoryExecutor
    implements PricingRulesRepository {
  const PricingRulesRepositoryImpl(this._remote);

  final PricingRulesRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<PricingRule>>> list({int? productId}) =>
      execute(() async => (await _remote.list()).toEither());

  @override
  Future<Either<Failure, PricingRule>> get(int id) =>
      execute(() async => (await _remote.get(id)).toEither());

  @override
  Future<Either<Failure, PricingRule>> save(PricingRuleDraft draft) =>
      execute(() async => (await _remote.save(draft)).toEither());

  @override
  Future<Either<Failure, PricingRule>> setStatus(int id, String status) =>
      execute(() async => (await _remote.setStatus(id, status)).toEither());

  @override
  Future<Either<Failure, Unit>> delete(int id) => execute(
    () async => (await _remote.delete(id)).toEither().map((_) => unit),
  );
}
