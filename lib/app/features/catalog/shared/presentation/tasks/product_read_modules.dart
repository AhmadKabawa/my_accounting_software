import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/product_variant_batch.dart';
import '../../domain/variant_scope.dart';
import 'product_module.dart';
import 'product_task_keys.dart';
import 'product_variant_batch_panel.dart';

typedef ProductVariantBatchLoader =
    Future<Either<Failure, ProductVariantBatch>> Function(
      int productId,
      ProductVariantBatchKind kind,
    );
typedef ProductVariantBatchSaver =
    Future<Either<Failure, Unit>> Function(
      int productId,
      DateTime updatedAt,
      Map<String, Object?> payload,
    );

void registerProductReadModules(
  ProductModuleRegistry registry, {
  required ProductVariantBatchLoader loadBatch,
  required ProductVariantBatchSaver saveBatch,
}) {
  const manage = Permission('catalog.manage');
  final view = Permission.anyOf(const [Permission('catalog.view'), manage]);
  for (final (kind, title, permission) in [
    (ProductVariantBatchKind.barcode, ProductTaskKeys.barcode, manage),
    (ProductVariantBatchKind.unit, ProductTaskKeys.unit, manage),
    (ProductVariantBatchKind.status, ProductTaskKeys.status, view),
  ]) {
    registry.register(
      ProductModule(
        id: kind.name,
        title: title,
        view: permission,
        act: manage,
        scopes: VariantScopeKind.values.toSet(),
        load: (productId) async =>
            (await loadBatch(productId, kind)).map<Object?>((data) => data),
        activityModule: kind.name,
        buildPanel: (request, data) => ProductVariantBatchPanel(
          request: request,
          title: title,
          data: data as ProductVariantBatch,
          save: saveBatch,
        ),
      ),
    );
  }
}
