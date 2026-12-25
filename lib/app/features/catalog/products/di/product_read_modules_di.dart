import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/use_cases/get_product_header_summary_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/product_variant_batch.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variant_unit_record.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variants_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/presentation/print_quick_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_read_modules.dart';

void registerProductReadModulesDI(ProductModuleRegistry registry) {
  registerProductPrintModule(registry);
  registerProductReadModules(
    registry,
    loadBatch: _load,
    saveBatch: (productId, updatedAt, payload) async {
      if (!sl<AccessCubit>().can(const Permission('catalog.manage'))) {
        return const Left(PermissionFailure());
      }
      final result = await sl<ProductDefinitionRepository>().save(
        ProductDefinitionSaveCommand(
          productId: productId,
          expectedUpdatedAt: updatedAt,
          payload: payload,
        ),
      );
      return result.map((_) => unit);
    },
  );
}

Future<Either<Failure, ProductVariantBatch>> _load(
  int productId,
  ProductVariantBatchKind kind,
) async {
  final summary = await sl<GetProductHeaderSummaryUseCase>()(productId);
  return summary.fold((failure) async => Left(failure), (header) async {
    final repository = sl<VariantsRepository>();
    final rowsRequest = repository.load(productId);
    final unitsRequest = kind == ProductVariantBatchKind.unit
        ? repository.loadUnits()
        : null;
    final barcodesRequest = kind == ProductVariantBatchKind.barcode
        ? sl<ProductBarcodesRepository>().load(productId)
        : null;
    final rows = await rowsRequest;
    final units =
        await unitsRequest ?? const Right<Failure, List<VariantUnitRecord>>([]);
    final Either<Failure, ProductBarcodesData?> barcodes =
        await barcodesRequest ?? const Right(null);
    return rows.flatMap(
      (variants) => units.flatMap(
        (choices) => barcodes.map(
          (data) => ProductVariantBatch(
            kind: kind,
            updatedAt: header.updatedAt,
            variants: variants,
            units: choices,
            barcodes: data?.entries ?? const [],
          ),
        ),
      ),
    );
  });
}
