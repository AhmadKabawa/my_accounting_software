import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import '../../domain/variant_scope.dart';
import '../../domain/allowed_price_list.dart';
import '../widgets/catalog_entity_picker_field.dart';
import '../widgets/scope_lookup_field.dart';
import '../widgets/scope_picker.dart';
import 'product_identity_strip.dart';
import 'product_module.dart';
import 'product_price_keys.dart';
import 'product_task_keys.dart';

class ProductPricePanel extends StatefulWidget {
  const ProductPricePanel({
    super.key,
    required this.request,
    required this.pricing,
    required this.lists,
  });
  final ProductModuleRequest request;
  final ProductPricingRepository pricing;
  final List<AllowedPriceList> lists;
  @override
  State<ProductPricePanel> createState() => _ProductPricePanelState();
}

class _ProductPricePanelState extends State<ProductPricePanel> {
  final _amount = TextEditingController();
  late VariantScope<int> _scope;
  AllowedPriceList? _list;
  ProductPricingCurrency? _currency;
  bool _busy = false;
  Failure? _failure;
  List<ProductVariantPricing>? _current;
  bool _currentFailed = false;
  Set<int> get _ids =>
      VariantScopeResolver.resolve(_scope, widget.request.product.scopeRows);
  bool get _valid =>
      _ids.isNotEmpty &&
      _ids.length <= 500 &&
      _list != null &&
      _currency?.id == _list?.currencyId &&
      (Decimal.tryParse(_amount.text.trim()) ?? -Decimal.one) >= Decimal.zero;
  @override
  void initState() {
    super.initState();
    _scope = widget.request.initialScope is WholeProduct<int>
        ? Variants<int>({})
        : widget.request.initialScope;
  }

  void _dirty() {
    widget.request.controller.setDirty(true);
    setState(() => _failure = null);
  }

  Future<void> _selectList(List<int> ids) async {
    final selected = widget.lists
        .where((list) => ids.contains(list.id))
        .firstOrNull;
    setState(() {
      _list = selected;
      _currency = null;
      _failure = null;
      _current = null;
      _currentFailed = false;
      if (widget.request.initialScope is WholeProduct<int> &&
          widget.request.product.priceUniform[selected?.id] == true) {
        _scope = const WholeProduct<int>();
      }
    });
    _dirty();
    if (selected == null) return;
    await _resolveCurrency();
    await _loadCurrent(selected.id);
  }

  Future<void> _loadCurrent(int listId) async {
    final result = await widget.pricing.getProductPricing(
      widget.request.product.id,
      listId,
    );
    if (!mounted || _list?.id != listId) return;
    setState(() {
      result.fold((_) => _currentFailed = true, (rows) => _current = rows);
    });
  }

  /// The price the selected variants have today, as one value or a range.
  String? _currentRange(Set<int> ids) {
    final values = [
      for (final row in _current ?? const <ProductVariantPricing>[])
        if (ids.contains(row.variantId) &&
            row.effectiveCurrencyId == _currency?.id)
          if (Decimal.tryParse('${row.effectivePrice}') case final value?)
            value,
    ]..sort();
    if (values.isEmpty) return null;
    return values.first == values.last
        ? '${values.first}'
        : '${values.first} – ${values.last}';
  }

  Future<void> _resolveCurrency() async {
    final list = _list;
    if (list == null || _busy) return;
    setState(() => _busy = true);
    final result = await widget.pricing.getCurrencies();
    if (!mounted) return;
    setState(() {
      _busy = false;
      result.fold(
        (failure) => _failure = failure,
        (rows) => _currency = rows
            .where((c) => c.id == list.currencyId && c.isActive)
            .firstOrNull,
      );
    });
  }

  Future<void> _execute() async {
    if (!_valid || _busy || widget.request.readOnly) return;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductPriceKeys.confirmTitle,
      messageKey: ProductPriceKeys.confirmBody,
      confirmLabelKey: ProductPriceKeys.apply,
      messageArgs: {
        'count': '${_ids.length}',
        'amount': _amount.text.trim(),
        'currency': _currency!.code,
      },
    );
    if (!confirmed || !mounted || !_valid || _busy) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    final result = await widget.pricing.setVariantsPrice(
      _ids.toList(),
      _list!.id,
      _amount.text.trim(),
      _currency!.id,
    );
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _busy = false;
        _failure = failure;
      }),
      (_) {
        if (sl.isRegistered<FlashMessages>()) {
          sl<FlashMessages>().post(ProductPriceKeys.done, MessageType.success);
        }
        widget.request.controller.setDirty(false);
        widget.request.invalidate();
      },
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.request.product;
    final ids = _ids;
    return WorkPanelShell(
      showSizeControls: false,
      title: ProductTaskKeys.price,
      identity: ProductIdentityStrip(product: product),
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
        readOnly: _busy || widget.request.readOnly,
        onChanged: (scope) {
          _scope = scope;
          _dirty();
        },
      ),
      controller: widget.request.controller,
      saveMode: WorkPanelSaveMode.immediate,
      busy: _busy,
      onClose: widget.request.onClose,
      onExecute: widget.request.readOnly ? null : _execute,
      executionEnabled: _valid,
      executeLabel: ProductPriceKeys.apply,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          if (widget.request.readOnly) const AppText(ProductTaskKeys.readOnly),
          if (widget.lists.isEmpty) const AppText(ProductPriceKeys.noLists),
          CatalogEntityPickerField<int>(
            options: [
              for (final list in widget.lists)
                AppEntityOption(
                  value: list.id,
                  label: list.name,
                  code: list.code,
                ),
            ],
            selected: [if (_list case final list?) list.id],
            label: ProductPriceKeys.list.tr(context: context),
            enabled: !_busy,
            readOnly: widget.request.readOnly,
            onChanged: _selectList,
          ),
          if (_currency case final currency?)
            AppText.raw(
              ProductPriceKeys.currency.tr(
                context: context,
                namedArgs: {'code': currency.code},
              ),
            )
          else if (_list != null) ...[
            const AppText(ProductPriceKeys.unresolved),
            AppButton(
              ProductPriceKeys.loadCurrency,
              onPressed: _busy ? null : _resolveCurrency,
            ),
          ],
          if (_list != null && ids.isNotEmpty)
            if (_currentRange(ids) case final range?)
              AppText.raw(
                ProductPriceKeys.current.tr(
                  context: context,
                  namedArgs: {'value': '$range ${_currency?.code ?? ''}'},
                ),
                type: AppTextType.titleSmall,
              )
            else if (_current != null || _currentFailed)
              const AppText(ProductPriceKeys.noCurrent),
          AppTextField(
            controller: _amount,
            labelKey: ProductPriceKeys.amount,
            enabled: !_busy && !widget.request.readOnly && _currency != null,
            onChanged: (_) => _dirty(),
          ),
          if (ids.length > 500) const AppText(ProductPriceKeys.maxTargets),
          if (_failure case final failure?) AppText(failure.messageKey),
        ],
      ),
      impact: ScopeSummary(
        total: product.variants.length,
        selectedLabels: [
          for (final row in product.variants)
            if (ids.contains(row.id)) row.sku,
        ],
      ),
    );
  }
}
