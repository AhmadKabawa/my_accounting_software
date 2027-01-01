import '../../domain/manual_prices.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'product_price_history.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import '../../domain/variant_scope.dart';
import '../../domain/allowed_price_list.dart';
import '../../domain/product_variant_facts_repository.dart';
import '../widgets/catalog_entity_picker_field.dart';
import '../widgets/scope_lookup_field.dart';
import '../widgets/scope_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/price_target_fields.dart';
import 'product_identity_strip.dart';
import 'product_module.dart';
import 'product_price_keys.dart';
import 'product_price_preview.dart';
import 'product_task_keys.dart';

part 'product_price_panel_view.part.dart';

class ProductPricePanel extends StatefulWidget {
  const ProductPricePanel({
    super.key,
    required this.request,
    required this.pricing,
    required this.lists,
    required this.facts,
    required this.branchId,
    this.prices, this.access,
  });
  final ManualPrices? prices;
  final AccessCubit? access;
  final ProductModuleRequest request;
  final ProductPricingRepository pricing;
  final List<AllowedPriceList> lists;
  final ProductVariantFactsRepository facts;
  final int? Function() branchId;
  @override
  State<ProductPricePanel> createState() => _ProductPricePanelState();
}

class _ProductPricePanelState extends State<ProductPricePanel> {
  final _amount = TextEditingController();
  late VariantScope<int> _scope;
  AllowedPriceList? _list;
  ProductPricingCurrency? _currency;
  List<ProductPricingCurrency> _currencies = const [];
  bool _busy = false;
  Failure? _failure;
  ProductPricePreview? _preview;
  bool _previewAttempted = false;
  int _revision = 0;

  bool get _authorized => widget.access?.can(const Permission('pricing.manage')) ?? true;
  bool get _historyAllowed => _authorized &&
      widget.access?.can(const Permission('audit.view')) == true;

  bool get _previewReady => _authorized &&
      (_preview?.matches(
        ids: _ids,
        listId: _list?.id,
        currencyId: _currency?.id,
        branchId: widget.branchId(),
        amount: Decimal.tryParse(_amount.text.trim()),
      ) ??
      false);
  Set<int> get _ids =>
      VariantScopeResolver.resolve(_scope, widget.request.product.scopeRows);
  bool get _valid =>
      _ids.isNotEmpty &&
      _ids.length <= 500 &&
      _list != null &&
      _currency != null &&
      (Decimal.tryParse(_amount.text.trim()) ?? Decimal.zero) > Decimal.zero;
  @override
  void initState() {
    super.initState();
    _scope = widget.request.initialScope is WholeProduct<int>
        ? Variants<int>({})
        : widget.request.initialScope;
  }

  void _dirty() {
    widget.request.controller.setDirty(true);
    _revision++;
    setState(() {
      _failure = null;
      _preview = null;
      _previewAttempted = false;
    });
  }

  Future<void> _selectList(List<int> ids) async {
    final selected = widget.lists
        .where((list) => ids.contains(list.id))
        .firstOrNull;
    setState(() {
      _list = selected;
      _currency = null;
      _failure = null;
      if (widget.request.initialScope is WholeProduct<int> &&
          widget.request.product.priceUniform[selected?.id] == true) {
        _scope = const WholeProduct<int>();
      }
    });
    _dirty();
    if (selected == null) return;
    await _resolveCurrency();
  }

  Future<void> _previewImpact() async {
    if (!_valid || _busy || widget.request.readOnly) return;
    final ids = _ids;
    final revision = _revision;
    final listId = _list!.id;
    final currencyId = _currency!.id;
    final branchId = widget.branchId();
    final amount = Decimal.parse(_amount.text.trim());
    setState(() {
      _busy = true;
      _failure = null;
      _preview = null;
      _previewAttempted = false;
    });
    final prices = widget.prices;
    if (prices == null || !_authorized) {
      setState(() { _busy = false; _failure = const PermissionFailure(); });
      return;
    }
    final result = await prices.preview(ids, listId, _amount.text.trim(), currencyId);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (revision != _revision || branchId != widget.branchId() || !_authorized) return;
      _previewAttempted = true;
      result.fold((failure) => _failure = failure, (rows) {
        if (rows.length != ids.length || !rows.keys.toSet().containsAll(ids) ||
            rows.values.any((q) => q.currency != _list?.currencyId)) return;
        if (rows.values.any((q) => q.proposed <= Decimal.zero)) {
          _failure = const ValidationFailure(messageKey: ProductPriceKeys.roundsToZero);
          return;
        }
        _preview = ProductPricePreview(
          ids: ids,
          listId: listId,
          currencyId: currencyId,
          branchId: branchId,
          amount: amount,
          facts: const {},
          quotes: rows,
        );
      });
    });
  }

  Future<void> _resolveCurrency() async {
    final list = _list;
    if (list == null || _busy) return;
    setState(() => _busy = true);
    final result = await widget.pricing.getCurrencies();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (_list?.id != list.id) return;
      result.fold((failure) => _failure = failure, (rows) {
        _currencies = rows.where((c) => c.isActive).toList();
        _currency = _currencies
            .where((c) => c.id == list.currencyId)
            .firstOrNull;
      });
    });
  }

  void _selectCurrency(int? id) {
    final next = id ?? _list?.currencyId;
    _currency = _currencies.where((c) => c.id == next).firstOrNull;
    _dirty();
  }

  Future<void> _execute() async {
    if (!_valid || !_previewReady || _busy || widget.request.readOnly) return;
    final revision = _revision;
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
    if (!confirmed ||
        !mounted ||
        !_valid ||
        !_previewReady ||
        _busy ||
        revision != _revision ||
        widget.request.readOnly) {
      return;
    }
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
        _preview = null;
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
  Widget build(BuildContext context) => _buildPanel(context);
}
