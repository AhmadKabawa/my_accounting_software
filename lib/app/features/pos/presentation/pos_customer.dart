import 'dart:async';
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
  await showDialog<void>(context:context,builder:(_)=>_CustomerDialog(controller:c));
}
class _CustomerDialog extends StatefulWidget {
  const _CustomerDialog({required this.controller});
  final PosController controller;
  @override
  State<_CustomerDialog> createState()=>_CustomerDialogState();
}
class _CustomerDialogState extends State<_CustomerDialog> {
  PosController get c=>widget.controller;
  final search=TextEditingController();
  List<PosJson> rows=[];
  bool loading=true,more=false;
  int revision=0;
  Timer? debounce;
  @override
  void initState(){super.initState();_load();}
  @override
  void dispose(){debounce?.cancel();search.dispose();super.dispose();}
  Future<void> _load({bool append=false})async{
    final req=++revision;
    setState(()=>loading=true);
    try{
      final result=await c.repo.customers(c.session!,search.text,offset:append?rows.length:0);
      if(mounted&&req==revision)setState((){rows=append?[...rows,...result]:result;more=result.length==60;});
    }catch(e){c.report(e);}
    finally{if(mounted&&req==revision)setState(()=>loading=false);}
  }
  Future<void> _choose(int? id,String? name)async{
    await c.perform(()=>c.customer(id,name));
    if(!mounted)return;
    if(c.notice==null){
      final suggested=c.priceLists.where((p)=>p['is_suggested']==true&&p['price_list_id']!=c.basket!.listId);
      if(suggested.isNotEmpty&&await posConfirm(context,PosKeys.priceChanged)){
        await c.changeList(suggested.first);
      }
      if(mounted)Navigator.pop(context);
    }
  }
  @override
  Widget build(BuildContext context)=>AlertDialog(
    title:const AppText(PosKeys.customer),
    content:Column(mainAxisSize:MainAxisSize.min,children:[
      AppTextField(controller:search,labelKey:PosKeys.search,onChanged:(_){
        debounce?.cancel();debounce=Timer(const Duration(milliseconds:250),()=>_load());
      },onSubmitted:_load),
      if(loading)const LinearProgressIndicator(),
      PosPicker<int>(label:PosKeys.customer,selected:c.basket!.customerId,clearable:true,
        options:rows.map((r)=>AppEntityOption(value:r['id'] as int,label:r['name'].toString(),
          subtitle:r['phone']?.toString(),keywords:[r['phone']?.toString()??''])).toList(),
        onChanged:(id)=>_choose(id,id==null?null:rows.firstWhere((r)=>r['id']==id)['name'].toString())),
      if(more)AppButton(PosKeys.more,onPressed:loading?null:()=>_load(append:true),variant:AppButtonVariant.outlined),
      PosNotice(controller:c),
    ]),
    actions:[
      if(c.can('parties.quick_add'))AppButton(PosKeys.quickCustomer,onPressed:()async{
        try{
          final result=await _quick(context,c);
          if(result==null)return;
          final id=result['customer_id'] as int?;
          if(id==null){c.notice=PosKeys.error;c.changed();return;}
          final customer=await c.repo.customerContext(c.session!,id,c.basket!.currency);
          if(mounted)await _choose(id,customer['name'].toString());
        }catch(e){c.report(e);}
      }),
      AppButton(PosKeys.cancel,onPressed:()=>Navigator.pop(context),variant:AppButtonVariant.outlined),
    ]);
}

Future<PosJson?> _quick(BuildContext context,PosController c)async{
  final name=TextEditingController(),phone=TextEditingController();
  try{
    final accepted=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(
      title:const AppText(PosKeys.quickCustomer),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        AppTextField(controller:name,labelKey:PosKeys.customerName,isRequired:true),
        AppTextField(controller:phone,labelKey:PosKeys.phone,keyboardType:TextInputType.phone,isRequired:true),
      ]),
      actions:[
        AppButton(PosKeys.cancel,onPressed:()=>Navigator.pop(context,false)),
        AppButton(PosKeys.confirm,onPressed:()=>Navigator.pop(context,true)),
      ]));
    if(accepted!=true||name.text.trim().isEmpty||phone.text.trim().isEmpty)return null;
    return c.repo.rpc('quick_add_customer',{'p_name':name.text.trim(),'p_phone':posNumber(phone.text.trim())});
  }finally{name.dispose();phone.dispose();}
}
