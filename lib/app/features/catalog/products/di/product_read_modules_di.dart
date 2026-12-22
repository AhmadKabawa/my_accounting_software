import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variants_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_read_modules.dart';

void registerProductReadModulesDI(ProductModuleRegistry registry) {
  registerProductReadModules(
    registry,
    barcodes: (productId) async =>
        (await sl<ProductBarcodesRepository>().load(productId)).map((data) {
          final result = <int, List<String>>{};
          for (final entry in data.entries) {
            result.putIfAbsent(entry.variantId, () => []).add(entry.barcode);
          }
          return result;
        }),
    units: (productId) async {
      final repository = sl<VariantsRepository>();
      final variants = await repository.load(productId);
      return variants.fold<Future<Either<Failure, ProductReadFacts>>>(
        (failure) async => Left(failure),
        (rows) async => (await repository.loadUnits()).map((units) {
          final names = {for (final unit in units) unit.id: unit.label};
          return {
            for (final row in rows)
              if (names[row.unitId] case final name?) row.id: [name],
          };
        }),
      );
    },
  );
}
