import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/widgets/product_preview_card.dart';
import '../../domain/variant_scope.dart';
import 'product_identity_strip.dart';
import 'product_module.dart';
import 'product_task_keys.dart';

/// The visual identity preview shared with product details. Metadata is
/// requested only when this module is opened.
void registerProductPreviewModule(
  ProductModuleRegistry registry, {
  required Future<Either<Failure, ProductPreviewData>> Function(int productId)
  loadPreview,
}) {
  final view = Permission.anyOf(const [
    Permission('catalog.view'),
    Permission('catalog.manage'),
    Permission('sales.view'),
    Permission('pricing.manage'),
    Permission('inventory.view'),
    Permission('costs.view'),
    Permission('purchasing.view'),
  ]);
  registry.register(
    ProductModule(
      id: 'preview',
      title: ProductTaskKeys.preview,
      view: view,
      act: view,
      scopes: VariantScopeKind.values.toSet(),
      readOnly: true,
      activityModule: 'preview',
      load: (productId) async =>
          (await loadPreview(productId)).map<Object?>((data) => data),
      buildPanel: (request, data) => WorkPanelShell(
        title: ProductTaskKeys.preview,
        identity: request.header?.call(false) ??
            ProductIdentityStrip(product: request.product, compact: true),
        scope: const SizedBox.shrink(),
        body: Builder(
          builder: (context) => Align(
            alignment: AlignmentDirectional.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: AppComponentSize.cardWidth.of(context),
              ),
              child: ProductPreviewCard(
                data as ProductPreviewData,
                visualOnly: true,
              ),
            ),
          ),
        ),
        controller: request.controller,
        saveMode: WorkPanelSaveMode.readOnly,
        showSizeControls: false,
        onClose: request.onClose,
      ),
    ),
  );
}
