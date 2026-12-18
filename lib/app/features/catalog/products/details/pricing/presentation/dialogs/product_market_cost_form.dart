import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';

class MarketCostForm extends StatefulWidget {
  const MarketCostForm({
    super.key,
    required this.ids,
    required this.currencies,
  });
  final List<int> ids;
  final List<ProductPricingCurrency> currencies;
  @override
  State<MarketCostForm> createState() => _MarketCostFormState();
}

class _MarketCostFormState extends State<MarketCostForm> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  int? _currencyId;
  int? _initialCurrencyId;
  ProductPricingKeys? _error;

  @override
  void initState() {
    super.initState();
    _currencyId = widget.currencies
        .firstWhere(
          (currency) => currency.isBase,
          orElse: () => widget.currencies.first,
        )
        .id;
    _initialCurrencyId = _currencyId;
  }

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      if (!Money.parse(_amount.text.trim(), _currencyId!).isPositive) {
        setState(() => _error = ProductPricingKeys.amountRequired);
        return;
      }
    } on FormatException {
      setState(() => _error = ProductPricingKeys.amountRequired);
      return;
    }
    if (_currencyId == null) {
      setState(() => _error = ProductPricingKeys.marketCostCurrency);
      return;
    }
    if (_reason.text.trim().isEmpty) {
      setState(() => _error = ProductPricingKeys.reasonRequired);
      return;
    }
    Navigator.of(context).pop({
      'amount': _amount.text.trim(),
      'currency': _currencyId.toString(),
      'reason': _reason.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: ProductPricingKeys.addMarketCost,
    onSave: _save,
    saveEnabled:
        _amount.text.trim().isNotEmpty && _reason.text.trim().isNotEmpty,
    dirty:
        _amount.text.trim().isNotEmpty ||
        _reason.text.trim().isNotEmpty ||
        _currencyId != _initialCurrencyId,
    errorKey: _error,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw(
          ProductPricingKeys.marketCostPreview.tr(
            context: context,
            namedArgs: {'count': widget.ids.length.toString()},
          ),
        ),
        const InlineBanner(
          messageKey: ProductPricingKeys.marketCostDescription,
          variant: InlineBannerVariant.info,
        ),
        AppTextField(
          controller: _amount,
          labelKey: ProductPricingKeys.marketCostAmount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() => _error = null),
        ),
        SizedBox(height: context.ui.spacing.md),
        SearchableDropdown<int>(
          options: [for (final currency in widget.currencies) currency.id],
          labelKey: ProductPricingKeys.marketCostCurrency,
          optionLabel: (id) {
            final currency = widget.currencies.firstWhere(
              (item) => item.id == id,
            );
            return currency.code;
          },
          value: _currencyId,
          mode: SearchableDropdownMode.panel,
          clearable: false,
          showAllOption: false,
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _currencyId = value;
                _error = null;
              });
            }
          },
        ),
        SizedBox(height: context.ui.spacing.md),
        AppTextField(
          controller: _reason,
          labelKey: ProductPricingKeys.marketCostReason,
          maxLines: 2,
          onChanged: (_) => setState(() => _error = null),
        ),
      ],
    ),
  );
}
