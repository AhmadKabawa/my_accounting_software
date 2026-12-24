import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import '../../domain/product_variant_facts_repository.dart';
import '../../domain/variant_scope.dart';
import '../line/product_variant_matrix.dart';
import 'product_identity_strip.dart';
import 'product_module.dart';
import 'product_task_keys.dart';

/// Reuses the product disclosure matrix and context in the active work panel.
/// B78 runs only when this module is opened, not for the quick-action menu.
void registerProductPreviewModule(
  ProductModuleRegistry registry, {
  required ProductVariantFactsRepository facts,
  required AccessCubit access,
}) {
  const financialRead = [
    Permission('sales.view'),
    Permission('pricing.manage'),
    Permission('inventory.view'),
    Permission('costs.view'),
  ];
  final view = Permission.anyOf(const [
    Permission('catalog.view'), Permission('catalog.manage'),
    ...financialRead, Permission('purchasing.view'),
  ]);
  registry.register(ProductModule(
    id: 'preview',
    title: ProductTaskKeys.preview,
    view: view,
    act: view,
    scopes: VariantScopeKind.values.toSet(),
    readOnly: true,
    activityModule: 'preview',
    load: (productId) async {
      if (!access.canAny(financialRead)) {
        return const Right<Failure, Object?>(<int, ProductVariantFacts>{});
      }
      final result = await facts.load(
        productId, branchId: access.state.selectedBranchId,
      );
      return result.map<Object?>((rows) => rows);
    },
    buildPanel: (request, data) => WorkPanelShell(
      title: ProductTaskKeys.preview,
      identity: request.header?.call(false) ??
          ProductIdentityStrip(product: request.product, compact: true),
      scope: const SizedBox.shrink(),
      body: request.product.variants.isEmpty
          ? const AppText(ProductTaskKeys.noVariants)
          : ProductVariantMatrix(
              product: request.product,
              facts: data as Map<int, ProductVariantFacts>,
              initialSelection: request.initialScope is WholeProduct<int>
                  ? const {}
                  : VariantScopeResolver.resolve(
                      request.initialScope, request.product.scopeRows,
                    ),
              actionFor: (_, _) => null,
              onEditPrice: request.canEditModule?.call('price') == true
                  ? (ids) => request.openScoped?.call('price', ids)
                  : null,
              onEditCost: request.canEditModule?.call('cost') == true
                  ? (ids) => request.openScoped?.call('cost', ids)
                  : null,
            ),
      controller: request.controller,
      saveMode: WorkPanelSaveMode.readOnly,
      showSizeControls: false,
      onClose: request.onClose,
    ),
  ));
}
