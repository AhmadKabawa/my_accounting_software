import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';

class MarketCostForm extends StatefulWidget {
  const MarketCostForm({super.key, required this.ids, required this.currencies});
  final List<int> ids;
  final List<ProductPricingCurrency> currencies;
  @override
  State<MarketCostForm> createState() => _MarketCostFormState();
}

class _MarketCostFormState extends State<MarketCostForm> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  int? _currencyId;
  ProductPricingKeys? _error;

  @override
  void initState() {
    super.initState();
    _currencyId = widget.currencies.firstWhere((currency) => currency.isBase, orElse: () => widget.currencies.first).id;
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
    saveEnabled: _amount.text.trim().isNotEmpty && _reason.text.trim().isNotEmpty,
    dirty: _amount.text.trim().isNotEmpty || _reason.text.trim().isNotEmpty,
    errorKey: _error,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw(ProductPricingKeys.marketCostPreview.tr(
          context: context,
          namedArgs: {'count': widget.ids.length.toString()},
        )),
        const InlineBanner(messageKey: ProductPricingKeys.marketCostDescription, variant: InlineBannerVariant.info),
        AppTextField(
          controller: _amount,
          labelKey: ProductPricingKeys.marketCostAmount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() => _error = null),
        ),
        const AppText(ProductPricingKeys.marketCostCurrency),
        AppChipSelect<int>(
          multiple: false,
          options: widget.currencies.map((currency) => AppChipOption<int>(value: currency.id, label: currency.code)).toList(),
          selected: _currencyId == null ? const {} : {_currencyId!},
          onChanged: (values) {
            if (values.isNotEmpty) setState(() {
              _currencyId = values.first;
              _error = null;
            });
          },
        ),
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
