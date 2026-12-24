import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import '../../domain/variant_scope.dart';
import 'product_identity_strip.dart';
import '../widgets/scope_picker.dart';
import 'product_module.dart';
import 'product_task_keys.dart';

void registerProductQuantityModule(ProductModuleRegistry registry) {
  registry.register(
    ProductModule(
      id: 'quantity',
      title: ProductTaskKeys.quantity,
      view: const Permission('inventory.view'),
      act: const Permission('inventory.adjust'),
      scopes: VariantScopeKind.values.toSet(),
      readOnly: true,
      load: (_) async => const Right<Failure, Object?>(null),
      activityModule: 'quantity',
      buildPanel: (request, _) {
        final ids = VariantScopeResolver.resolve(
          request.initialScope, request.product.scopeRows,
        );
        return WorkPanelShell(
        showSizeControls: false,
        title: ProductTaskKeys.quantity,
        identity: request.header?.call(false) ??
            ProductIdentityStrip(product: request.product, compact: true),
        scope: ScopeSummary(
          total: request.product.variants.length,
          selectedLabels: [
            for (final row in request.product.variants)
              if (ids.contains(row.id)) row.sku,
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppText(ProductTaskKeys.quantityActivityOnly),
            if (request.activity case final activity?) activity,
          ],
        ),
        controller: request.controller,
        saveMode: WorkPanelSaveMode.readOnly,
        onClose: request.onClose,
        );
      },
    ),
  );
}
