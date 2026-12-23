import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import '../../domain/variant_scope.dart';
import 'product_identity_strip.dart';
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
      available: AppConfig.productActivity,
      readOnly: true,
      load: (_) async => const Right<Failure, Object?>(null),
      activityModule: 'quantity',
      buildPanel: (request, _) => WorkPanelShell(
        showSizeControls: false,
        title: ProductTaskKeys.quantity,
        identity: ProductIdentityStrip(product: request.product),
        scope: Builder(
          builder: (context) => AppText.raw(
            ProductTaskKeys.affectedVariants.tr(
              context: context,
              namedArgs: {
                'count':
                    '${VariantScopeResolver.resolve(request.initialScope, request.product.scopeRows).length}',
              },
            ),
          ),
        ),
        body: const AppText(ProductTaskKeys.quantityActivityOnly),
        controller: request.controller,
        saveMode: WorkPanelSaveMode.readOnly,
        onClose: request.onClose,
      ),
    ),
  );
}
