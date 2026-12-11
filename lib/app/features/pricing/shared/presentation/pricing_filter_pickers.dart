import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker_adapter.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list_query.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PriceListCurrencyFilter extends StatefulWidget {
  const PriceListCurrencyFilter({super.key, required this.query, required this.cubit});
  final PriceListQuery query;
  final PriceListListCubit cubit;
  @override
  State<PriceListCurrencyFilter> createState() => _PriceListCurrencyFilterState();
}

class _PriceListCurrencyFilterState extends State<PriceListCurrencyFilter> {
  List<PricingLookupOption> _rows = [];
  bool _loading = false;
  String? _error;
  @override
  void initState() { super.initState(); _load(''); }

  Future<void> _load(String search) async {
    setState(() { _loading = true; _error = null; });
    final result = await sl<PricingRepository>().getLookup('currencies', search: search);
    if (!mounted) return;
    result.fold((failure) => setState(() { _loading = false; _error = failure.messageKey.tr(context: context); }),
      (rows) => setState(() { _loading = false; _rows = rows; }));
  }

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final row in _rows) AppEntityOption(value: row.id, label: row.label, code: row.code),
      if (widget.query.currencyId != null && !_rows.any((x) => x.id == widget.query.currencyId))
        AppEntityOption(value: widget.query.currencyId!, label: widget.query.currencyCode ?? '', isActive: false),
    ];
    return AppEntityPickerAdapter<int>(
      label: PricingKeys.currency.tr(context: context), options: options,
      selected: widget.query.currencyId == null ? const [] : [widget.query.currencyId!],
      isLoading: _loading, loadError: _error, onRetry: () => _load(''),
      onQueryChanged: (query, filters, sort, direction) => _load(query),
      onChanged: (values) {
        final selected = values.isEmpty ? null : values.first;
        final matches = _rows.where((x) => x.id == selected).toList();
        final row = matches.isEmpty ? null : matches.first;
        widget.cubit.setCurrency(selected, row?.code ?? (selected == null ? null : widget.query.currencyCode));
      },
    );
  }
}


class PriceRuleCurrencyFilter extends StatefulWidget {
  const PriceRuleCurrencyFilter({super.key, required this.query, required this.cubit});
  final PriceRuleQuery query;
  final PriceRuleListCubit cubit;
  @override
  State<PriceRuleCurrencyFilter> createState() => _PriceRuleCurrencyFilterState();
}

class _PriceRuleCurrencyFilterState extends State<PriceRuleCurrencyFilter> {
  List<PricingLookupOption> _rows = [];
  bool _loading = false;
  String? _error;
  @override
  void initState() { super.initState(); _load(''); }

  Future<void> _load(String search) async {
    setState(() { _loading = true; _error = null; });
    final result = await sl<PricingRepository>().getLookup('currencies', search: search);
    if (!mounted) return;
    result.fold((failure) => setState(() { _loading = false; _error = failure.messageKey.tr(context: context); }),
      (rows) => setState(() { _loading = false; _rows = rows; }));
  }

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final row in _rows) AppEntityOption(value: row.id, label: row.label, code: row.code),
      if (widget.query.targetCurrencyId != null && !_rows.any((x) => x.id == widget.query.targetCurrencyId))
        AppEntityOption(value: widget.query.targetCurrencyId!, label: widget.query.targetCurrencyCode ?? '', isActive: false),
    ];
    return AppEntityPickerAdapter<int>(
      label: PricingKeys.targetCurrency.tr(context: context), options: options,
      selected: widget.query.targetCurrencyId == null ? const [] : [widget.query.targetCurrencyId!],
      isLoading: _loading, loadError: _error, onRetry: () => _load(''),
      onQueryChanged: (query, filters, sort, direction) => _load(query),
      onChanged: (values) {
        final selected = values.isEmpty ? null : values.first;
        final matches = _rows.where((x) => x.id == selected).toList();
        final row = matches.isEmpty ? null : matches.first;
        widget.cubit.setTargetCurrency(selected, row?.code ?? (selected == null ? null : widget.query.targetCurrencyCode));
      },
    );
  }
}

class PriceRulePriceListFilter extends StatefulWidget {
  const PriceRulePriceListFilter({super.key, required this.query, required this.cubit});
  final PriceRuleQuery query;
  final PriceRuleListCubit cubit;
  @override
  State<PriceRulePriceListFilter> createState() => _PriceRulePriceListFilterState();
}

class _PriceRulePriceListFilterState extends State<PriceRulePriceListFilter> {
  List<PricingLookupOption> _rows = [];
  bool _loading = false;
  String? _error;
  @override
  void initState() { super.initState(); _load(''); }

  Future<void> _load(String search) async {
    setState(() { _loading = true; _error = null; });
    final result = await sl<PricingRepository>().getLookup('price_lists', search: search);
    if (!mounted) return;
    result.fold((failure) => setState(() { _loading = false; _error = failure.messageKey.tr(context: context); }),
      (rows) => setState(() { _loading = false; _rows = rows; }));
  }

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final row in _rows) AppEntityOption(value: row.id, label: row.label, code: row.code),
      if (widget.query.priceListId != null && !_rows.any((x) => x.id == widget.query.priceListId))
        AppEntityOption(value: widget.query.priceListId!, label: widget.query.priceListName ?? '', isActive: false),
    ];
    return AppEntityPicker<int>(
      label: PricingKeys.priceList.tr(context: context), options: options,
      selected: widget.query.priceListId == null ? const [] : [widget.query.priceListId!],
      isLoading: _loading, loadError: _error, onRetry: () => _load(''),
      onQueryChanged: (query, filters, sort, direction) => _load(query),
      onChanged: (values) {
        final selected = values.isEmpty ? null : values.first;
        final matches = _rows.where((x) => x.id == selected).toList();
        final row = matches.isEmpty ? null : matches.first;
        widget.cubit.setPriceList(selected, row?.label ?? (selected == null ? null : widget.query.priceListName));
      },
    );
  }
}
