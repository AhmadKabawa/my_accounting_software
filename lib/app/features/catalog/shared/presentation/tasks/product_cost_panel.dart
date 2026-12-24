import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:accounting_software/app/core/foundation/costs/cost_currency.dart';
import 'package:accounting_software/app/core/foundation/costs/cost_change_preview.dart';
import 'package:accounting_software/app/core/foundation/costs/cost_input_validator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import '../../domain/variant_scope.dart';
import '../widgets/catalog_entity_picker_field.dart';
import '../widgets/scope_lookup_field.dart';
import '../widgets/scope_picker.dart';
import 'product_cost_keys.dart';
import 'product_identity_strip.dart';
import 'product_module.dart';
import 'product_task_keys.dart';

class ProductCostPanel extends StatefulWidget {
  const ProductCostPanel({
    super.key,
    required this.request,
    required this.costs,
    required this.currencies,
  });
  final ProductModuleRequest request;
  final AccountingCostOperations costs;
  final List<CostCurrency> currencies;
  @override
  State<ProductCostPanel> createState() => _ProductCostPanelState();
}

class _ProductCostPanelState extends State<ProductCostPanel> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  late VariantScope<int> _scope;
  CostCurrency? _currency;
  bool _busy = false;
  bool _previewAttempted = false;
  List<CostChangePreview>? _preview;
  Failure? _failure;
  int _revision = 0;
  bool get _readOnly =>
      widget.request.readOnly || !AppConfig.workPanelCostBatch;
  Set<int> get _ids =>
      VariantScopeResolver.resolve(_scope, widget.request.product.scopeRows);
  bool get _valid =>
      _ids.isNotEmpty &&
      _ids.length <= 500 &&
      _currency != null &&
      CostInputValidator.validateCost(_amount.text) == null &&
      CostInputValidator.validateReason(_reason.text) == null;

  /// Execution needs a successful preview of exactly the current inputs.
  bool get _previewReady => _preview != null;

  @override
  void initState() {
    super.initState();
    _scope =
        widget.request.initialScope is WholeProduct<int> &&
            widget.request.product.costUniform != true
        ? Variants<int>({})
        : widget.request.initialScope;
    _currency = widget.currencies.where((c) => c.isBase).firstOrNull;
  }

  void _changed() {
    _revision++;
    setState(() {
      _preview = null;
      _previewAttempted = false;
      _failure = null;
    });
    widget.request.controller.setDirty(true);
  }

  Future<void> _previewImpact() async {
    if (!_valid || _busy) return;
    final ids = _ids;
    final revision = _revision;
    setState(() {
      _busy = true;
      _preview = null;
      _failure = null;
    });
    final result = await widget.costs.previewChange(
      variantIds: ids.toList(),
      newCost: _amount.text.trim(),
      currency: _currency,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (revision != _revision) return;
      _previewAttempted = true;
      result.fold((failure) => _failure = failure, (rows) {
        final previewIds = rows.map((row) => row.variantId).toSet();
        if (rows.length == ids.length && previewIds.containsAll(ids)) {
          _preview = rows;
        }
      });
    });
  }

  Future<void> _execute() async {
    if (_readOnly || !_valid || !_previewReady || _busy) return;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductCostKeys.confirmTitle,
      messageKey: ProductCostKeys.confirmBody,
      confirmLabelKey: ProductCostKeys.apply,
      messageArgs: {'count': '${_ids.length}'},
    );
    if (!confirmed || !mounted || !_valid || !_previewReady || _busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    final result = await widget.costs.setVariantsCost(
      variantIds: _ids.toList(),
      cost: _amount.text.trim(),
      currencyId: _currency!.id,
      reason: _reason.text.trim(),
    );
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _busy = false;
        _failure = failure;
      }),
      (_) {
        if (sl.isRegistered<FlashMessages>()) {
          sl<FlashMessages>().post(ProductCostKeys.done, MessageType.success);
        }
        widget.request.controller.setDirty(false);
        widget.request.invalidate();
      },
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.request.product;
    final ids = _ids;
    final labels = {for (final row in product.variants) row.id: row.sku};
    return WorkPanelShell(
      showSizeControls: false,
      title: ProductTaskKeys.accountingCost,
      identity: widget.request.header?.call(_busy) ??
          ProductIdentityStrip(product: product),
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
          for (final row in product.variants) ScopeOption(row.id, row.sku),
        ],
        readOnly: _busy || _readOnly,
        onChanged: (scope) {
          _scope = scope;
          widget.request.onScopeChanged?.call(scope);
          _changed();
        },
      ),
      controller: widget.request.controller,
      saveMode: WorkPanelSaveMode.immediate,
      onClose: widget.request.onClose,
      busy: _busy,
      onExecute: _readOnly ? null : _execute,
      executionEnabled: _valid && _previewReady,
      executeLabel: ProductCostKeys.apply,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          AppText(switch (product.costUniform) {
            true => ProductCostKeys.uniform,
            false => ProductCostKeys.mixed,
            null => ProductCostKeys.unknown,
          }),
          const AppText(ProductCostKeys.warning),
          if (_readOnly)
            AppText(
              widget.request.readOnly
                  ? ProductTaskKeys.readOnly
                  : ProductCostKeys.unavailable,
            ),
          if (!_readOnly) ...[
            CatalogEntityPickerField<int>(
              options: [
                for (final currency in widget.currencies)
                  AppEntityOption(value: currency.id, label: currency.label),
              ],
              selected: [if (_currency case final currency?) currency.id],
              label: ProductCostKeys.currency.tr(context: context),
              enabled: !_busy,
              clearable: false,
              onChanged: (ids) {
                _currency = widget.currencies
                    .where((c) => ids.contains(c.id))
                    .firstOrNull;
                _changed();
              },
            ),
            AppTextField(
              controller: _amount,
              enabled: !_busy,
              labelKey: ProductCostKeys.amount,
              onChanged: (_) => _changed(),
            ),
            AppTextField(
              controller: _reason,
              enabled: !_busy,
              labelKey: ProductCostKeys.reason,
              onChanged: (_) => _changed(),
            ),
            if (ids.length > 500) const AppText(ProductCostKeys.maxTargets),
            AppButton(
              ProductCostKeys.preview,
              onPressed: _valid && !_busy ? _previewImpact : null,
            ),
            if (_previewAttempted && _preview == null && _failure == null)
              const AppText(ProductCostKeys.previewFailed),
            if (_failure case final failure?) AppText(failure.messageKey),
          ],
        ],
      ),
      impact: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.xs,
        children: [
          ScopeSummary(
            total: product.variants.length,
            selectedLabels: [for (final id in ids) labels[id] ?? id.toString()],
          ),
          if (widget.currencies.where((item) => item.isBase).firstOrNull
              case final base? when _previewReady)
            AppText.raw(
              ProductCostKeys.previewCurrency.tr(
                context: context,
                namedArgs: {'code': base.code},
              ),
            ),
          for (final row in _preview ?? const <CostChangePreview>[])
            AppText.raw(
              '${labels[row.variantId] ?? row.variantId} · '
              '${ProductCostKeys.result.tr(context: context, namedArgs: {'qty': row.quantityOnHand, 'old': row.oldAverageCost, 'new': row.newAverageCost, 'delta': row.valuationDelta})}',
              type: AppTextType.bodySmall,
            ),
        ],
      ),
    );
  }
}
