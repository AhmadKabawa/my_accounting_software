import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import '../domain/product_variant_record.dart';
import '../domain/variant_unit_record.dart';
import '../domain/variant_options_record.dart';
import '../domain/variants_repository.dart';
import 'variants_remote_data_source.dart';

class VariantsRepositoryImpl
    with RepositoryExecutor
    implements VariantsRepository {
  const VariantsRepositoryImpl(this._remote);
  final VariantsRemoteDataSource _remote;
  @override
  Future<Either<Failure, List<ProductVariantRecord>>> load(int productId) =>
      execute(() async => (await _remote.load(productId)).toEither());

  @override
  Future<Either<Failure, VariantOptionsRecord>> loadOptions(int productId) =>
      execute(() async => (await _remote.loadOptions(productId)).toEither());

  @override
  Future<Either<Failure, List<String>>> reserveVariantSkus(
    List<String> baseSkus,
  ) => execute(
    () async => (await _remote.reserveVariantSkus(baseSkus)).toEither(),
  );

  @override
  Future<Either<Failure, List<VariantUnitRecord>>> loadUnits() =>
      execute(() async => (await _remote.loadUnits()).toEither());
}
