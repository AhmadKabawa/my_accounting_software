import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

Future<void> showPosCustomer(BuildContext context,PosController c)async{
  try {
    final rows=await c.repo.customers();
    if(!context.mounted)return;
    await showDialog<void>(context:context,builder:(context)=>AlertDialog(
      title:const AppText(PosKeys.customer),
      content:PosPicker<int>(label:PosKeys.customer,selected:c.basket!.customerId,clearable:true,
        options:rows.map((r){
          final party=r['parties'] as Map;
          return AppEntityOption(value:r['id'] as int,label:party['name'].toString(),
            subtitle:party['phone']?.toString(),keywords:[party['phone']?.toString()??'']);
        }).toList(),
        onChanged:(id)async{
          final name=id==null?null:(rows.firstWhere((r)=>r['id']==id)['parties'] as Map)['name'].toString();
          await c.perform(()=>c.customer(id,name));
          if(context.mounted)Navigator.pop(context);
        }),
      actions:[
        if(c.can('parties.quick_add'))AppButton(PosKeys.quickCustomer,onPressed:()async{
          final result=await _quick(context,c);
          if(result==null)return;
          final id=result['customer_id'] as int?;
          if(id==null){c.notice=PosKeys.error;c.changed();return;}
          await c.perform(()=>c.customer(id,result['name']?.toString()));
          if(context.mounted)Navigator.pop(context);
        }),
        AppButton(PosKeys.cancel,onPressed:()=>Navigator.pop(context),variant:AppButtonVariant.outlined),
      ]));
  }catch(e){c.report(e);}
}

Future<PosJson?> _quick(BuildContext context,PosController c)async{
  final name=TextEditingController(),phone=TextEditingController();
  try{
    final accepted=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(
      title:const AppText(PosKeys.quickCustomer),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        AppTextField(controller:name,labelKey:PosKeys.name,isRequired:true),
        AppTextField(controller:phone,labelKey:PosKeys.phone,keyboardType:TextInputType.phone,isRequired:true),
      ]),
      actions:[
        AppButton(PosKeys.cancel,onPressed:()=>Navigator.pop(context,false)),
        AppButton(PosKeys.confirm,onPressed:()=>Navigator.pop(context,true)),
      ]));
    if(accepted!=true||name.text.trim().isEmpty||phone.text.trim().isEmpty)return null;
    final result=await c.repo.rpc('quick_add_customer',{'p_name':name.text.trim(),'p_phone':phone.text.trim()});
    return {...result,'name':name.text.trim()};
  }finally{name.dispose();phone.dispose();}
}
