import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';

abstract interface class ProductBarcodesRepository {
  Future<Either<Failure, ProductBarcodesData>> load(int productId);\n\n  Future<Either<Failure, BarcodeOwner?>> findOwner(String barcode);
}
