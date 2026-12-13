import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';

class ProductMarketCostDialog {
  static Future<void> add(BuildContext context,List<int> ids,List<ProductPricingCurrency> currencies) async {
    if(ids.isEmpty||currencies.isEmpty) return;
    final values=await showAppFormDialog<Map<String,String>>(context,(_) => _MarketCostForm(ids:ids,currencies:currencies));
    if(values==null||!context.mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: ProductPricingKeys.marketCostPreviewTitle,
      messageKey: ProductPricingKeys.marketCostPreview,
      messageArgs: {'count': ids.length.toString()},
      severity: ConfirmDialogSeverity.warning,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<ProductPricingCubit>().setVariantsMarketCost(
      ids,
      values['amount']!,
      int.parse(values['currency']!),
      values['reason']!,
    );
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
    final currencyId = _currencyId;
    if (currencyId == null) {
      setState(() => _error = ProductPricingKeys.marketCostCurrency);
      return;
    }
    var validAmount = false;
    try {
      validAmount = Money.parse(_amount.text.trim(), currencyId).isPositive;
    } catch (_) {
      validAmount = false;
    }
    if (!validAmount) {
      setState(() => _error = ProductPricingKeys.amountRequired);
      return;
    }
    if (_reason.text.trim().isEmpty) {
      setState(() => _error = ProductPricingKeys.reasonRequired);
      return;
    }
    Navigator.of(context).pop({
      'amount': _amount.text.trim(),
      'currency': currencyId.toString(),
      'reason': _reason.text.trim(),
    });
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
