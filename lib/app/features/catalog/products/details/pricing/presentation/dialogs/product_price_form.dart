import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

class ProductPriceForm extends StatefulWidget {
  const _ProductPriceForm({
    required this.list,
    required this.decimalPlaces,
    required this.roundingMethod,
    required this.roundingIncrement,
    required this.scheduledCount,
    required this.variants,
    required this.exchangeRate,
    required this.rateIsPriceToBase,
    required this.currencies,
    required this.baseCurrencyId,
  });
  final ProductPricingPriceList list;
  final int? decimalPlaces;
  final String? roundingMethod;
  final String? roundingIncrement;
  final int scheduledCount;
  final List<ProductVariantPricing> variants;
  final String? exchangeRate;
  final bool rateIsPriceToBase;
  final List<ProductPricingCurrency> currencies;
  final int? baseCurrencyId;

  @override
  State<ProductPriceForm> createState() => _ProductPriceFormState();
}

class ProductPriceFormState extends State<ProductPriceForm> {
  final _amount = TextEditingController();
  ProductPricingKeys? _error;
  int? _currencyId;

  @override
  void initState() {
    super.initState();
    _currencyId = widget.baseCurrencyId;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      final currencyId = _currencyId;
      if (currencyId == null ||
          !Money.parse(_amount.text.trim(), currencyId).isPositive) {
        setState(() => _error = ProductPricingKeys.amountRequired);
        return;
      }
    } catch (_) {
      setState(() => _error = ProductPricingKeys.amountRequired);
      return;
    }
    Navigator.of(context).pop((_amount.text.trim(), _currencyId!));
  }

  @override
  Widget build(BuildContext context) => AppFormDialog(
    titleKey: ProductPricingKeys.enterPrice,
    onSave: _save,
    saveEnabled: _amount.text.trim().isNotEmpty && _currencyId != null,
    dirty:
        _amount.text.trim().isNotEmpty || _currencyId != widget.baseCurrencyId,
    errorKey: _error,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw(
          ProductPricingKeys.priceEditImpact.tr(
            context: context,
            namedArgs: {
              'count': widget.variants.length.toString(),
              'list': widget.list.name,
              'manual': widget.variants
                  .where((row) => row.manualPrice != null)
                  .length
                  .toString(),
              'scheduled': widget.scheduledCount.toString(),
            },
          ),
        ),
        SizedBox(height: context.ui.spacing.md),
        SearchableDropdown<int>(
          options: [for (final currency in widget.currencies) currency.id],
          labelKey: ProductPricingKeys.currency,
          optionLabel: (id) {
            final currency = widget.currencies.firstWhere(
              (item) => item.id == id,
            );
            return '${currency.label} (${currency.code})';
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
        if (_currencyId != null && _currencyId != widget.baseCurrencyId)
          const InlineBanner(
            messageKey: ProductPricingKeys.fixedNonBaseWarning,
            variant: InlineBannerVariant.warning,
          ),
        AppTextField(
          controller: _amount,
          labelKey: ProductPricingKeys.amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() => _error = null),
        ),
        if (_currencyId == widget.baseCurrencyId &&
            widget.decimalPlaces != null &&
            (ProductPricingFormatters.tryDecimal(
                      _amount.text,
                    )?.compareTo(Decimal.zero) ??
                    0) >
                0)
          Directionality(
            textDirection: TextDirection.ltr,
            child: AppText.raw(
              ProductPricingKeys.roundedPreview.tr(
                context: context,
                namedArgs: {
                  'amount': ProductPricingFormatters.formatPrice(
                    context,
                    _amount.text,
                    widget.list,
                    widget.decimalPlaces,
                    widget.roundingMethod,
                    widget.roundingIncrement,
                  ),
                },
              ),
            ),
          ),
        if (widget.scheduledCount > 0)
          const InlineBanner(
            messageKey: ProductPricingKeys.scheduledWarning,
            variant: InlineBannerVariant.warning,
          ),
        if (_currencyId == widget.baseCurrencyId &&
            ProductPricingFormatters.wouldBeBelowCost(
              _amount.text,
              widget.variants,
              widget.exchangeRate,
              widget.rateIsPriceToBase,
            ))
          const InlineBanner(
            messageKey: ProductPricingKeys.belowCost,
            variant: InlineBannerVariant.warning,
          ),
      ],
    ),
  );
}
