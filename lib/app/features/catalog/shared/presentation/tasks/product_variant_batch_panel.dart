import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/product_variant_batch.dart';
import '../../domain/variant_scope.dart';
import '../widgets/scope_lookup_field.dart';
import '../widgets/scope_picker.dart';
import 'product_identity_strip.dart';
import 'product_module.dart';
import 'product_read_modules.dart';
import 'product_task_keys.dart';

class ProductVariantBatchPanel extends StatefulWidget {
  const ProductVariantBatchPanel({
    super.key,
    required this.request,
    required this.title,
    required this.data,
    required this.save,
  });

  final ProductModuleRequest request;
  final AppKey title;
  final ProductVariantBatch data;
  final ProductVariantBatchSaver save;

  @override
  State<ProductVariantBatchPanel> createState() =>
      _ProductVariantBatchPanelState();
}

class _ProductVariantBatchPanelState extends State<ProductVariantBatchPanel> {
  late VariantScope<int> _scope = widget.request.initialScope;
  int? _unit;
  bool? _active;
  bool _busy = false;
  Failure? _failure;

  Set<int> get _ids =>
      VariantScopeResolver.resolve(_scope, widget.request.product.scopeRows);

  bool get _hasOperation => switch (widget.data.kind) {
    ProductVariantBatchKind.barcode => true,
    ProductVariantBatchKind.unit => _unit != null,
    ProductVariantBatchKind.status => _active != null,
  };

  void _changed(VoidCallback change) {
    setState(() {
      change();
      _failure = null;
    });
    widget.request.controller.setDirty(_hasOperation);
  }

  Future<void> _apply() async {
    if (_busy || widget.request.readOnly || !_hasOperation) return;
    final targets = widget.data.targets(_ids, unitId: _unit, active: _active);
    if (targets.isEmpty || targets.length > 500) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    widget.request.controller.setDirty(true);
    final result = await widget.save(
      widget.request.product.id,
      widget.data.updatedAt,
      widget.data.payload(targets, unitId: _unit, active: _active),
    );
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _busy = false;
        _failure = failure;
      }),
      (_) {
        widget.request.controller.setDirty(false);
        if (sl.isRegistered<FlashMessages>()) {
          sl<FlashMessages>().post(
            ProductTaskKeys.batchSaved,
            MessageType.success,
          );
        }
        widget.request.invalidate();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.request.product;
    final ids = _ids;
    final editable = !widget.request.readOnly;
    final targets = editable
        ? widget.data.targets(ids, unitId: _unit, active: _active)
        : const [];
    final kind = widget.data.kind;
    final unitNames = {
      for (final unit in widget.data.units) unit.id: unit.label,
    };
    return WorkPanelShell(
      showSizeControls: false,
      title: widget.title,
      identity: widget.request.header?.call(_busy) ??
          ProductIdentityStrip(product: product, compact: true),
      scope: ScopePicker<int>(
        scope: _scope,
        colors: [
          for (final color in product.colors)
            ScopeOption(color.id, color.name, swatchHex: color.swatchHex),
        ],
        sizes: [
          for (final size in product.sizes) ScopeOption(size.id, size.name),
        ],
        variants: [
          for (final variant in product.variants)
            ScopeOption(variant.id, variant.sku),
        ],
        readOnly: _busy,
        onChanged: (scope) {
          widget.request.onScopeChanged?.call(scope);
          if (editable) {
            _changed(() => _scope = scope);
          } else {
            setState(() => _scope = scope);
          }
        },
      ),
      controller: widget.request.controller,
      saveMode: editable
          ? WorkPanelSaveMode.immediate
          : WorkPanelSaveMode.readOnly,
      busy: _busy,
      onExecute: editable ? _apply : null,
      executionEnabled: targets.isNotEmpty && targets.length <= 500,
      executeLabel: kind == ProductVariantBatchKind.barcode
          ? ProductTaskKeys.batchBarcode
          : CommonKeys.save,
      onClose: widget.request.onClose,
      impact: editable && _hasOperation
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: context.ui.spacing.xs,
              children: [
                AppText.raw(
                  ProductTaskKeys.batchImpact.tr(
                    context: context,
                    namedArgs: {
                      'count': '${targets.length}',
                      'total': '${product.variants.length}',
                    },
                  ),
                ),
                if (ids.length > targets.length)
                  AppText.raw(
                    ProductTaskKeys.batchSkipped.tr(
                      context: context,
                      namedArgs: {'count': '${ids.length - targets.length}'},
                    ),
                  ),
                if (targets.length > 500)
                  const AppText(ProductTaskKeys.batchLimit),
              ],
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          if (editable && kind == ProductVariantBatchKind.unit)
            CoreEntityPickerField<int>.fromSource(
              label: ProductTaskKeys.unit.tr(context: context),
              source: EntityPickerSource(
                canRead: !_busy,
                options: [
                  for (final unit in widget.data.units)
                    AppEntityOption(value: unit.id, label: unit.label),
                ],
              ),
              selected: [?_unit],
              onChanged: (ids) => _changed(() => _unit = ids.firstOrNull),
            ),
          if (editable && kind == ProductVariantBatchKind.status)
            CoreEntityPickerField<bool>.fromSource(
              label: ProductTaskKeys.status.tr(context: context),
              source: EntityPickerSource(
                canRead: !_busy,
                options: [
                  AppEntityOption(
                    value: true,
                    label: ProductTaskKeys.activeVariant.tr(context: context),
                  ),
                  AppEntityOption(
                    value: false,
                    label: ProductTaskKeys.inactiveVariant.tr(context: context),
                  ),
                ],
              ),
              selected: [?_active],
              onChanged: (ids) => _changed(() => _active = ids.firstOrNull),
            ),
          ScopeSummary(
            total: product.variants.length,
            selectedLabels: [for (final row in product.variants) if (ids.contains(row.id)) row.sku],
          ),
          if (_failure case final failure?)
            InlineBanner(
              messageKey: failure.messageKey,
              variant: InlineBannerVariant.error,
            ),
          if (ids.isEmpty) const AppText(CommonKeys.noValue),
          for (final row in widget.data.variants)
            if (ids.contains(row.id))
              Wrap(
                spacing: context.ui.spacing.md,
                runSpacing: context.ui.spacing.xs,
                children: [
                  AppText.raw(row.sku, type: AppTextType.codeMono),
                  if (kind == ProductVariantBatchKind.status)
                    AppText(
                      row.isActive
                          ? ProductTaskKeys.activeVariant
                          : ProductTaskKeys.inactiveVariant,
                    )
                  else if (unitNames[row.unitId] case final name?
                      when kind == ProductVariantBatchKind.unit)
                    AppText.raw(name)
                  else if (kind == ProductVariantBatchKind.barcode)
                    for (final entry in widget.data.barcodes)
                      if (entry.variantId == row.id && entry.isActive)
                        AppText.raw(entry.barcode, type: AppTextType.codeMono),
                ],
              ),
        ],
      ),
    );
  }
}
