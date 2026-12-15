import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';

class ProductBarcodesRepositoryImpl
    with RepositoryExecutor
    implements ProductBarcodesRepository {
  const ProductBarcodesRepositoryImpl(this._remote);

  final ProductBarcodesRemoteDataSource _remote;

  @override
  Future<Either<Failure, ProductBarcodesData>> load(int productId) =>
      execute(
        () async => (await _remote.load(productId)).toEither(),
      );
  @override
  Future<Either<Failure, BarcodeOwner?>> findOwner(String barcode) =>
      execute(() async => (await _remote.findOwner(barcode)).toEither());

  @override
  Future<Either<Failure, Map<String, BarcodeOwner>>> findOwners(List<String> barcodes) =>
      execute(() async => (await _remote.findOwners(barcodes)).toEither());


}
