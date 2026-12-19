import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PriceRulePriceListFilter extends StatefulWidget {
  const PriceRulePriceListFilter({
    super.key,
    required this.query,
    required this.cubit,
  });
  final PriceRuleQuery query;
  final PriceRuleListCubit cubit;
  @override
  State<PriceRulePriceListFilter> createState() =>
      _PriceRulePriceListFilterState();
}

class _PriceRulePriceListFilterState extends State<PriceRulePriceListFilter> {
  List<PricingLookupOption> _rows = [];
  bool _loading = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load('');
  }

  Future<void> _load(String search) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await sl<PricingRepository>().getLookup(
      'price_lists',
      search: search,
    );
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.messageKey.tr(context: context);
      }),
      (rows) => setState(() {
        _loading = false;
        _rows = rows;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final row in _rows)
        AppEntityOption(value: row.id, label: row.label, code: row.code),
      if (widget.query.priceListId != null &&
          !_rows.any((x) => x.id == widget.query.priceListId))
        AppEntityOption(
          value: widget.query.priceListId!,
          label: widget.query.priceListName ?? '',
          isActive: false,
        ),
    ];
    return CoreEntityPickerField<int>(
      label: PricingKeys.priceList.tr(context: context),
      options: options,
      selected: widget.query.priceListId == null
          ? const []
          : [widget.query.priceListId!],
      isLoading: _loading,
      loadError: _error,
      onRetry: () => _load(''),
      onQueryChanged: (query, filters, sort, direction) => _load(query),
      onChanged: (values) {
        final selected = values.isEmpty ? null : values.first;
        final matches = _rows.where((x) => x.id == selected).toList();
        final row = matches.isEmpty ? null : matches.first;
        widget.cubit.setPriceList(
          selected,
          row?.label ?? (selected == null ? null : widget.query.priceListName),
        );
      },
    );
  }
}
