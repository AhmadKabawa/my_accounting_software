import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_big_number_input.dart';

class PosClose extends StatefulWidget {
  const PosClose({super.key,required this.controller,required this.session});
  final PosController controller;
  final int session;
  @override
  State<PosClose> createState()=>_PosCloseState();
}
class _PosCloseState extends State<PosClose> {
  PosController get c=>widget.controller;
  final counts=<int,TextEditingController>{};
  final reasons=<int,TextEditingController>{};
  PosJson? summary;
  List<PosJson>? review;
  bool busy=true;
  @override
  void initState(){super.initState();_load();}
  Future<void> _load() async {
    try{
      final rows=await c.repo.rows('pos_cash_currencies',{'p_session':widget.session});
      final result=await c.repo.rpc('pos_shift_summary',{'p_session':widget.session});
      if(!mounted)return;
      setState((){
        summary=result;
        for(final row in rows){final id=row['currency_id'] as int;counts[id]=TextEditingController();reasons[id]=TextEditingController();}
      });
    }catch(e){c.report(e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  void dispose(){for(final v in [...counts.values,...reasons.values]){v.dispose();}super.dispose();}
  List<PosJson> _counts()=>[
    for(final entry in counts.entries)
      {'currency_id':entry.key,'counted_amount':posDecimal(posNumber(entry.value.text)).toString()}
  ];
  Future<void> _review()async{
    if(busy)return;
    setState(()=>busy=true);
    try{
      final result=await c.repo.rows('pos_expected_cash',{'p_session':widget.session,'p_counts':_counts()});
      if(mounted)setState(()=>review=result);
    }catch(e){c.report(e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> _close()async{
    if(busy||review==null)return;
    for(final row in review!){
      if(posDecimal(row['difference'])!=Decimal.zero&&reasons[row['currency_id']]!.text.trim().isEmpty){
        c.notice=PosKeys.reason;c.changed();return;
      }
    }
    if(!await posConfirm(context,PosKeys.closeConfirm)||!mounted)return;
    setState(()=>busy=true);
    try {
      await c.repo.rpc('pos_close_shift',{'p_session':widget.session,'p_counts':[
        for(final row in review!) {...row,'reason':reasons[row['currency_id']]!.text.trim()}
      ]});
      if(mounted)Navigator.pop(context,true);
    }catch(e){c.report(e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  Widget build(BuildContext context)=>AlertDialog(
    title:const AppText(PosKeys.close),
    content:SizedBox(width:AppComponentSize.transactionDialogWidth.of(context),
      child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        if(summary!=null)...[
          AppText.raw('${PosKeys.invoiceCount.tr(context:context)}: ${summary!['invoice_count']}'),
          if((summary!['held_count'] as int)>0)const AppText(PosKeys.heldBeforeClose),
          // Do not display cash tender totals before the cashier submits counts.
          if(review!=null)for(final row in posRows(summary!['sales']))
            Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
              const AppText(PosKeys.total),
              posMoney(c,Money.fromRaw(row['amount'],row['currency_id'] as int)),
            ]),
          if(review!=null)for(final row in posRows(summary!['tenders']))
            Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
              AppText.raw(row['payment_method'].toString()),
              posMoney(c,Money.fromRaw(row['amount'],row['currency_id'] as int)),
            ]),
        ],
        const AppText(PosKeys.blind),
        for(final entry in counts.entries)...[
          AppText.raw(posCurrencyName(c,entry.key),type:AppTextType.titleMedium),
          BigNumberInput(controller:entry.value,label:PosKeys.count,
            enabled:!busy&&review==null),
        ],
        if(review!=null)for(final row in review!)...[
          const Divider(),
          AppText.raw(posCurrencyName(c,row['currency_id'] as int)),
          const AppText(PosKeys.expected),
          posMoney(c,Money.fromRaw(row['expected_amount'],row['currency_id'] as int)),
          const AppText(PosKeys.difference),
          posMoney(c,Money.fromRaw(row['difference'],row['currency_id'] as int),large:true),
          if(posDecimal(row['difference'])!=Decimal.zero)
            AppTextField(controller:reasons[row['currency_id']]!,labelKey:PosKeys.reason,
              enabled:!busy,isRequired:true),
        ],
        if(busy)const LinearProgressIndicator(),
        PosNotice(controller:c),
      ]))),
    actions:[
      AppButton(PosKeys.cancel,onPressed:busy?null:()=>Navigator.pop(context,false),
        variant:AppButtonVariant.outlined),
      if(review==null)AppButton(PosKeys.preview,onPressed:busy||counts.isEmpty?null:_review)
      else AppButton(PosKeys.close,onPressed:busy?null:_close,variant:AppButtonVariant.danger),
    ],
  );
}
