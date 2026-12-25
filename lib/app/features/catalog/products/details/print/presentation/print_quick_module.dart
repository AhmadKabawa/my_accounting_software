import 'dart:async';
import 'package:dartz/dartz.dart' show Right;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/variant_scope.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_identity_strip.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/scope_picker.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/variant_choice_field.dart';
import '../domain/product_print_loader.dart';
import 'print_tab_cubit.dart';

/// Registers label printing as a quick-edit control.
void registerProductPrintModule(ProductModuleRegistry registry) {
  final view = Permission.anyOf(const [
    Permission('catalog.view'),
    Permission('catalog.manage'),
  ]);
  registry.register(
    ProductModule(
      id: 'print',
      title: K.tab,
      view: view,
      act: view,
      scopes: VariantScopeKind.values.toSet(),
      load: (_) async => const Right<Failure, Object?>(null),
      activityModule: 'print',
      buildPanel: (request, _) => ProductPrintModulePanel(request: request),
    ),
  );
}

/// Quick printing. Templates, composition and printing all come from
/// [PrintTabCubit], the same engine as the product-page print tab.
class ProductPrintModulePanel extends StatefulWidget {
  const ProductPrintModulePanel({super.key, required this.request});

  final ProductModuleRequest request;

  @override
  State<ProductPrintModulePanel> createState() =>
      _ProductPrintModulePanelState();
}

class _ProductPrintModulePanelState extends State<ProductPrintModulePanel> {
  late final PrintTabCubit _cubit = PrintTabCubit(
    sl<ProductPrintLoader>(),
    sl<PrintTemplateRepository>(),
    sl<PrintDocumentService>(),
  );
  late VariantScope<int> _scope = widget.request.initialScope;
  int _copies = 1;

  List<int> get _ids => VariantScopeResolver.resolve(
    _scope,
    widget.request.product.scopeRows,
  ).toList();

  @override
  void initState() {
    super.initState();
    unawaited(_cubit.refresh(ids: _ids));
    unawaited(_cubit.start(PrintTemplateKind.label));
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  void _setCopies(int value) {
    if (value < 1 || value > LabelLimits.maxCopies) return;
    setState(() => _copies = value);
    _cubit.setCopies(_ids, value);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PrintTabCubit, PrintTabState>(
        bloc: _cubit,
        builder: (context, state) {
          final product = widget.request.product;
          final ids = _ids;
          final ready = state.readyVariantIds.length;
          final outcome = state.outcome;
          return WorkPanelShell(
            showSizeControls: false,
            title: K.tab,
            identity:
                widget.request.header?.call(state.sending) ??
                ProductIdentityStrip(product: product, compact: true),
            scope: ScopePicker<int>(
              scope: _scope,
              colors: [
                for (final color in product.colors)
                  ScopeOption(color.id, color.name, swatchHex: color.swatchHex),
              ],
              sizes: [
                for (final size in product.sizes)
                  ScopeOption(size.id, size.name),
              ],
              variants: [
                for (final variant in product.variants)
                  ScopeOption(variant.id, variant.sku),
              ],
              readOnly: state.sending,
              onChanged: (scope) {
                widget.request.onScopeChanged?.call(scope);
                setState(() => _scope = scope);
                unawaited(_cubit.refresh(ids: _ids));
                _cubit.setCopies(_ids, _copies);
              },
            ),
            controller: widget.request.controller,
            saveMode: WorkPanelSaveMode.immediate,
            busy: state.sending,
            onExecute: () => unawaited(_cubit.send()),
            executionEnabled: state.canPrint,
            executeLabel: K.tab,
            onClose: widget.request.onClose,
            impact: ids.isEmpty
                ? null
                : AppText.raw(
                    '${K.readiness.tr(context: context)}: '
                    '$ready / ${ids.length}',
                  ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.sm,
              children: [
                if (state.message case final message?)
                  InlineBanner(
                    messageKey: message,
                    variant: InlineBannerVariant.error,
                  ),
                if (ids.isEmpty) const AppText(K.select),
                const AppText(K.template),
                VariantChoiceField<StoredPrintTemplate>(
                  enabled: !state.sending,
                  options: [
                    for (final item
                        in state.templates?.templates ??
                            const <StoredPrintTemplate>[])
                      AppChipOption(
                        value: item,
                        label:
                            BuiltInPrintTemplates.nameKey(
                              item.template,
                            )?.tr(context: context) ??
                            item.template.name,
                      ),
                  ],
                  selected: state.template,
                  onChanged: (item) {
                    if (item != null) _cubit.selectTemplate(item);
                  },
                ),
                const AppText(K.copies),
                Wrap(
                  spacing: context.ui.spacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppButton.raw(
                      '−',
                      variant: AppButtonVariant.outlined,
                      onPressed: () => _setCopies(_copies - 1),
                    ),
                    AppText.raw('$_copies'),
                    AppButton.raw(
                      '+',
                      variant: AppButtonVariant.outlined,
                      onPressed: () => _setCopies(_copies + 1),
                    ),
                  ],
                ),
                if (state.busy) const AppText(K.loading),
                for (final variant in product.variants)
                  if (ids.contains(variant.id))
                    if (state.readiness(variant.id) case final key?
                        when key != K.ready)
                      AppText.raw(
                        '${variant.sku} · ${key.tr(context: context)}',
                      ),
                if (ready > 0 && ready < ids.length)
                  AppButton(
                    K.printReady,
                    variant: AppButtonVariant.outlined,
                    onPressed: state.canPrintReady
                        ? () => unawaited(_cubit.sendReadyOnly())
                        : null,
                  ),
                if (outcome != null) AppText(printOutcomeMessage(outcome)),
              ],
            ),
          );
        },
      );
}
