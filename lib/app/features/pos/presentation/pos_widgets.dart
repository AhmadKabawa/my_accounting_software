import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';

CurrencyDisplay posCurrency(PosController controller,int id) {
  final info=controller.currencies[id]!;
  return CurrencyDisplay(currencyId:id,decimalPlaces:info['decimal_places'] as int,
    label:info['code'] as String,
    roundingMethod:MoneyRoundingMethod.fromCode(info['rounding_method'] as String));
}
Widget posMoney(PosController controller,Money money,{bool large=false,bool approx=false}) =>
    AppBatchedMoneyText(money:money,keepNative:true,currency:posCurrency(controller,money.currencyId),
      textType:large?AppTextType.amountKpi:AppTextType.amountTable,nativeApproximate:approx);

String posCurrencyName(PosController controller,int id) => controller.currencies[id]?['code']?.toString()??'#$id';

class PosAction extends StatelessWidget {
  const PosAction(this.label,{super.key,required this.onPressed,this.primary=false,this.large=false});
  final AppKey label;
  final VoidCallback? onPressed;
  final bool primary,large;
  @override
  Widget build(BuildContext context)=>SizedBox(
    height:(large?AppComponentSize.posPay:AppComponentSize.large).of(context),
    child:AppButton(label,onPressed:onPressed,size:AppButtonSize.large,
      variant:primary?AppButtonVariant.primary:AppButtonVariant.outlined));
}

Future<bool> posConfirm(BuildContext context,AppKey prompt) async =>
    await showDialog<bool>(context:context,builder:(context)=>AlertDialog(
      title:AppText(prompt),actions:[
        AppButton(PosKeys.cancel,onPressed:()=>Navigator.pop(context,false),
          variant:AppButtonVariant.outlined,autofocus:true),
        AppButton(PosKeys.confirm,onPressed:()=>Navigator.pop(context,true)),
      ]))??false;

Future<String?> posAmountDialog(BuildContext context,AppKey label,String initial) async {
  final value=TextEditingController(text:initial);
  try {
    return await showDialog<String>(context:context,builder:(context)=>AlertDialog(
      title:AppText(label),
      content:AppMoneyInput.amount(controller:value,amountLabel:label,
        onSubmitted:()=>Navigator.pop(context,posNumber(value.text))),
      actions:[
        AppButton(PosKeys.cancel,onPressed:()=>Navigator.pop(context)),
        AppButton(PosKeys.confirm,onPressed:()=>Navigator.pop(context,posNumber(value.text))),
      ]));
  } finally {value.dispose();}
}

class PosPicker<T> extends StatelessWidget {
  const PosPicker({super.key,required this.label,required this.options,
    required this.selected,required this.onChanged,this.enabled=true,this.clearable=false});
  final AppKey label;
  final List<AppEntityOption<T>> options;
  final T? selected;
  final ValueChanged<T?> onChanged;
  final bool enabled,clearable;
  @override
  Widget build(BuildContext context)=>CoreEntityPickerField<T>(
    label:label.tr(context:context),options:options,selected:[if(selected!=null)selected as T],
    clearable:clearable,enabled:enabled,
    onChanged:(values)=>onChanged(values.isEmpty?null:values.first));
}

class PosNotice extends StatelessWidget {
  const PosNotice({super.key,required this.controller});
  final PosController controller;
  @override
  Widget build(BuildContext context) {
    final notice=controller.notice;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(!controller.online)const AppText(PosKeys.offline,type:AppTextType.titleSmall),
      if(notice!=null)AppText(notice,type:AppTextType.titleSmall,
        color:Theme.of(context).colorScheme.error),
      if(controller.busy)const LinearProgressIndicator(),
    ]);
  }
}
