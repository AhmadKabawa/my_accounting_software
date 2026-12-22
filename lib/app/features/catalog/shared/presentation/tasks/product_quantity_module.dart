import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import '../../domain/variant_scope.dart';
import 'product_identity_strip.dart';
import 'product_module.dart';
import 'product_quantity_keys.dart';
import 'product_quantity_matrix.dart';
import 'product_task_keys.dart';

void registerProductQuantityModule(ProductModuleRegistry registry) {
  registry.register(
    ProductModule(
      id: 'quantity',
      title: ProductTaskKeys.quantity,
      view: Permission.anyOf(const [
        Permission('inventory.view'),
        Permission('inventory.adjust'),
      ]),
      act: const Permission('inventory.adjust'),
      scopes: VariantScopeKind.values.toSet(),
      available:
          false, // adjust-only balance read and atomic count-draft contract are unverified.
      load: (_) async => const Left<Failure, Object?>(PermissionFailure()),
      activityModule: 'quantity',
      buildPanel: (request, _) => WorkPanelShell(
        title: ProductTaskKeys.quantity,
        identity: ProductIdentityStrip(product: request.product),
        scope: const AppText(ProductQuantityKeys.unavailable),
        body: ProductQuantityMatrix(
          product: request.product,
          onChanged: (_) {},
          readOnly: true,
        ),
        controller: request.controller,
        saveMode: WorkPanelSaveMode.draft,
        onClose: request.onClose,
      ),
    ),
  );
}
