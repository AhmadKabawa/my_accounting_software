import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';

class ProductMarketCostDialog {
  static Future<void> add(BuildContext context,List<int> ids,List<ProductPricingCurrency> currencies) async {
    if(ids.isEmpty||currencies.isEmpty) return;
    final values=await showAppFormDialog<Map<String,String>>(context,(_) => _MarketCostForm(ids:ids,currencies:currencies));
    if(values==null||!context.mounted) return;
    final cubit = context.read<ProductPricingCubit>();
    final impact = _previewImpact(context, cubit.state, ids, values);
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductPricingKeys.marketCostPreviewTitle,
      messageKey: ProductPricingKeys.marketCostPreviewImpact,
      messageArgs: {
        'count': ids.length.toString(),
        'impact': impact,
      },
      severity: ConfirmDialogSeverity.warning,
    );
    if (!confirmed || !context.mounted) return;
    await cubit.setVariantsMarketCost(
      ids,values['amount']!,int.parse(values['currency']!),values['reason']!);
  }

  static String _previewImpact(
    BuildContext context,
    ProductPricingState state,
    List<int> ids,
    Map<String, String> values,
  ) {
    final base = state.baseCurrency;
    final list = state.selectedPriceList;
    if (base == null || list == null) {
      return ProductPricingKeys.marketCostPreviewUnavailable.tr(context: context);
    }
    final inputCurrencyId = int.parse(values['currency']!);
    final amount = Decimal.parse(values['amount']!);
    Decimal? inputToBase;
    if (inputCurrencyId == base.id) {
      inputToBase = Decimal.fromInt(1);
    } else {
      final now = DateTime.now().toUtc();
      final rates = state.approvedExchangeRates.where((rate) =>
        !rate.rateDate.toUtc().isAfter(now) &&
        ((rate.fromCurrencyId == inputCurrencyId && rate.toCurrencyId == base.id) ||
         (rate.fromCurrencyId == base.id && rate.toCurrencyId == inputCurrencyId))
      ).toList()..sort((a, b) => b.rateDate.compareTo(a.rateDate));
      if (rates.isNotEmpty) {
        final rate = Decimal.parse(rates.first.rate);
        inputToBase = rates.first.fromCurrencyId == inputCurrencyId
            ? rate
            : (Decimal.fromInt(1) / rate).toDecimal(scaleOnInfinitePrecision: 18);
      }
    }
    Decimal? basePerList;
    if (list.currencyId == base.id) {
      basePerList = Decimal.fromInt(1);
    } else if (state.exchangeRate != null) {
      final rate = Decimal.parse(state.exchangeRate!);
      basePerList = state.exchangeRateIsPriceToBase
          ? rate
          : (Decimal.fromInt(1) / rate).toDecimal(scaleOnInfinitePrecision: 18);
    }
    if (inputToBase == null || basePerList == null || inputToBase <= Decimal.zero || basePerList <= Decimal.zero) {
      return ProductPricingKeys.marketCostPreviewUnavailable.tr(context: context);
    }
    final baseCost = amount * inputToBase;
    final listCurrency = state.currenciesById[list.currencyId];
    final lines = <String>[];
    for (final id in ids) {
      final variantRows = state.variants.where((row) => row.variantId == id);
      if (variantRows.isEmpty) continue;
      final variant = variantRows.first;
      final label = variant.sku;
      if (variant.manualPrice != null) {
        lines.add('$label: ${ProductPricingKeys.marketCostManualUnchanged.tr(context: context)}');
        continue;
      }
      if (state.rulePricingUnavailable) {
        lines.add('$label: ${ProductPricingKeys.marketCostPreviewUnavailable.tr(context: context)}');
        continue;
      }
      final ruleRows = state.rulePrices.where((row) => row.variantId == id);
      if (ruleRows.isEmpty) {
        lines.add('$label: ${ProductPricingKeys.marketCostNoRule.tr(context: context)}');
        continue;
      }
      if (ruleRows.first.ruleCostBasis == 'average') {
        lines.add('$label: ${ProductPricingKeys.marketCostAverageUnchanged.tr(context: context)}');
        continue;
      }
      final rule = ruleRows.first;
      if (state.rulePricingUnavailable || rule.rulePercentage == null || listCurrency == null) {
        lines.add('$label: ${ProductPricingKeys.marketCostPreviewUnavailable.tr(context: context)}');
        continue;
      }
      final percentage = (Decimal.parse(rule.rulePercentage!) / Decimal.fromInt(100)).toDecimal(scaleOnInfinitePrecision: 18);
      final baseSellingPrice = switch (rule.ruleMethod) {
        'markup' => baseCost * (Decimal.fromInt(1) + percentage),
        'margin' when percentage < Decimal.fromInt(1) => (baseCost / (Decimal.fromInt(1) - percentage)).toDecimal(scaleOnInfinitePrecision: 18),
        _ => null,
      };
      if (baseSellingPrice == null) {
        lines.add('$label: ${ProductPricingKeys.marketCostPreviewUnavailable.tr(context: context)}');
        continue;
      }
      final projected = ProductPricingFormatters.formatLookupMoney(
        context,
        (baseSellingPrice / basePerList).toDecimal(scaleOnInfinitePrecision: 18).toString(),
        listCurrency,
      );
      final current = rule.rulePrice == null
          ? ProductPricingKeys.notAvailable.tr(context: context)
          : ProductPricingFormatters.formatLookupMoney(context, rule.rulePrice!, listCurrency);
      lines.add('$label: $current → $projected');
    }
    return lines.isEmpty ? ProductPricingKeys.marketCostPreviewUnavailable.tr(context: context) : lines.join('\n');
  }
}

class _MarketCostForm extends StatefulWidget {
  const _MarketCostForm({required this.ids,required this.currencies});
  final List<int> ids;
  final List<ProductPricingCurrency> currencies;
  @override State<_MarketCostForm> createState()=>_MarketCostFormState();
}
class _MarketCostFormState extends State<_MarketCostForm> {
  final _amount=TextEditingController();
  final _reason=TextEditingController();
  int? _currencyId;
  ProductPricingKeys? _error;
  @override void initState(){
    super.initState();
    _currencyId=widget.currencies.firstWhere((c)=>c.isBase,orElse:()=>widget.currencies.first).id;
  }
  @override void dispose(){_amount.dispose();_reason.dispose();super.dispose();}
  Future<void> _save() async {
    final parsed=num.tryParse(_amount.text.trim());
    if(parsed==null||!parsed.isFinite||parsed<=0){setState(()=>_error=ProductPricingKeys.amountRequired);return;}
    if(_currencyId==null){setState(()=>_error=ProductPricingKeys.marketCostCurrency);return;}
    if(_reason.text.trim().isEmpty){setState(()=>_error=ProductPricingKeys.reasonRequired);return;}
    Navigator.of(context).pop({'amount':_amount.text.trim(),'currency':_currencyId.toString(),'reason':_reason.text.trim()});
  }
  @override Widget build(BuildContext context)=>AppFormDialog(
    titleKey:ProductPricingKeys.addMarketCost,onSave:_save,
    saveEnabled:_amount.text.trim().isNotEmpty&&_reason.text.trim().isNotEmpty,
    dirty:_amount.text.trim().isNotEmpty||_reason.text.trim().isNotEmpty,errorKey:_error,
    child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      AppText.raw(ProductPricingKeys.marketCostPreview.tr(context:context,namedArgs:{'count':widget.ids.length.toString()})),
      const InlineBanner(messageKey:ProductPricingKeys.marketCostDescription,variant:InlineBannerVariant.info),
      AppTextField(controller:_amount,labelKey:ProductPricingKeys.marketCostAmount,
        keyboardType:const TextInputType.numberWithOptions(decimal:true),textDirection:TextDirection.ltr,
        onChanged:(_)=>setState(()=>_error=null)),
      const AppText(ProductPricingKeys.marketCostCurrency),
      AppChipSelect<int>(multiple:false,
        options:widget.currencies.map((c)=>AppChipOption<int>(value:c.id,label:c.code)).toList(),
        selected:_currencyId==null?const {}:{_currencyId!},
        onChanged:(values){
          if(values.isNotEmpty) setState(() {
            _currencyId=values.first;
            _error=null;
          });
        }),
      AppTextField(controller:_reason,labelKey:ProductPricingKeys.marketCostReason,maxLines:2,
        onChanged:(_)=>setState(()=>_error=null)),
    ]),
  );
}
