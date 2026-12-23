import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import '../../domain/variant_scope.dart';
import 'product_identity_strip.dart';
import 'product_module.dart';
import 'product_task_keys.dart';

typedef ProductReadFacts = Map<int, List<String>>;
typedef ProductReadLoader =
    Future<Either<Failure, ProductReadFacts>> Function(int);

void registerProductReadModules(
  ProductModuleRegistry registry, {
  required ProductReadLoader barcodes,
  required ProductReadLoader units,
}) {
  const manage = Permission('catalog.manage');
  final view = Permission.anyOf(const [Permission('catalog.view'), manage]);
  for (final (id, title, permission, loader) in [
    ('barcode', ProductTaskKeys.barcode, manage, barcodes),
    ('unit', ProductTaskKeys.unit, manage, units),
    ('status', ProductTaskKeys.status, view, null),
  ]) {
    registry.register(
      ProductModule(
        id: id,
        title: title,
        view: permission,
        act: manage,
        readOnly: true,
        scopes: VariantScopeKind.values.toSet(),
        load: loader == null
            ? (_) async => const Right<Failure, Object?>(null)
            : (productId) async =>
                  (await loader(productId)).map<Object?>((data) => data),
        activityModule: id,
        buildPanel: (request, data) => _ReadPanel(
          request: request,
          title: title,
          facts: data as ProductReadFacts?,
        ),
      ),
    );
  }
}

class _ReadPanel extends StatelessWidget {
  const _ReadPanel({required this.request, required this.title, this.facts});
  final ProductModuleRequest request;
  final AppKey title;
  final ProductReadFacts? facts;

  @override
  Widget build(BuildContext context) {
    final ids = VariantScopeResolver.resolve(
      request.initialScope,
      request.product.scopeRows,
    );
    return WorkPanelShell(
      showSizeControls: false,
      title: title,
      identity: ProductIdentityStrip(product: request.product),
      scope: AppText.raw(
        ProductTaskKeys.affectedVariants.tr(
          context: context,
          namedArgs: {'count': '${ids.length}'},
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          if (ids.isEmpty) const AppText(CommonKeys.noValue),
          for (final variant in request.product.variants)
            if (ids.contains(variant.id))
              Wrap(
                spacing: context.ui.spacing.md,
                runSpacing: context.ui.spacing.xs,
                children: [
                  AppText.raw(variant.sku, type: AppTextType.codeMono),
                  if (title == ProductTaskKeys.status)
                    AppText(
                      variant.active
                          ? ProductTaskKeys.activeVariant
                          : ProductTaskKeys.inactiveVariant,
                    )
                  else if (facts?[variant.id] case final values?
                      when values.isNotEmpty)
                    AppText.raw(values.join(' · '))
                  else
                    const AppText(CommonKeys.noValue),
                ],
              ),
        ],
      ),
      controller: request.controller,
      saveMode: WorkPanelSaveMode.readOnly,
      onClose: request.onClose,
    );
  }
}
