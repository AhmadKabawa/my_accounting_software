import 'dart:async';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_variant_matrix.dart';

class PosCatalog extends StatefulWidget {
  const PosCatalog({super.key,required this.controller,required this.focus,required this.onAdded});
  final PosController controller;
  final FocusNode focus;
  final VoidCallback onAdded;
  @override
  State<PosCatalog> createState()=>_PosCatalogState();
}
class _PosCatalogState extends State<PosCatalog> {
  PosController get c=>widget.controller;
  final search=TextEditingController();
  List<PosVariant> products=[];
  List<PosJson> categories=[];
  int? category;
  String? color,size;
  bool available=true,busy=true,hasMore=false;
  Timer? debounce;
  int _revision=0;
  @override
  void initState(){super.initState();_load();_categories();}
  @override
  void dispose(){debounce?.cancel();search.dispose();super.dispose();}
  Future<void> _categories()async{
    try{final result=await c.repo.categories();if(mounted)setState(()=>categories=result);}catch(e){c.report(e);}
  }
  Future<void> _load({bool more=false})async{
    final revision=++_revision;
    setState(()=>busy=true);
    try{
      final result=await c.repo.catalog(c.session!,c.basket!.listId,search.text,
        available:available,category:category,color:color,size:size,invoiceCurrency:c.basket!.currency,offset:more?products.length:0);
      if(mounted&&revision==_revision)setState((){
        products=more?[...products,...result]:result;hasMore=result.length==60;
      });
    }catch(e){c.report(e);}
    finally{if(mounted&&revision==_revision)setState(()=>busy=false);}
  }
  void _search(String _) {
    debounce?.cancel();debounce=Timer(const Duration(milliseconds:250),()=>_load());
  }
  @override
  Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    AppTextField(controller:search,labelKey:PosKeys.search,focusNode:widget.focus,onChanged:_search,
      onSubmitted:()=>_load()),
    Wrap(spacing:context.ui.spacing.sm,children:[
      AppButton(available?PosKeys.available:PosKeys.all,onPressed:(){available=!available;_load();},
        variant:available?AppButtonVariant.primary:AppButtonVariant.outlined),
      if(category!=null||color!=null||size!=null)AppButton(PosKeys.clear,onPressed:(){
        category=null;color=null;size=null;_load();
      },variant:AppButtonVariant.outlined),
    ]),
    PosPicker<int>(label:PosKeys.category,selected:category,clearable:true,
      options:categories.map((r)=>AppEntityOption(value:r['id'] as int,label:r['name'].toString())).toList(),
      onChanged:(v){category=v;_load();}),
    Row(children:[
      Expanded(child:PosPicker<String>(label:PosKeys.color,selected:color,clearable:true,
        options:{for(final p in products)if(p.json['color_name']!=null)p.json['color_name'].toString()}
          .map((v)=>AppEntityOption(value:v,label:v)).toList(),
        onChanged:(v){color=v;_load();})),
      Expanded(child:PosPicker<String>(label:PosKeys.size,selected:size,clearable:true,
        options:{for(final p in products)if(p.json['size_name']!=null)p.json['size_name'].toString()}
          .map((v)=>AppEntityOption(value:v,label:v)).toList(),
        onChanged:(v){size=v;_load();})),
    ]),
    if(busy)const LinearProgressIndicator(),
    if(!busy&&products.isEmpty)const AppText(PosKeys.noResults),
    Expanded(child:ListView.builder(itemCount:products.length+(hasMore?1:0),
      itemBuilder:(context,index){
        if(index==products.length)return AppButton(PosKeys.more,onPressed:busy?null:()=>_load(more:true));
        final item=products[index];
        return Padding(padding:EdgeInsets.only(bottom:context.ui.spacing.xs),
          child:AppCard(onTap:!c.editable?null:()async{
            try{
              final chosen=await showPosMatrix(context,c,item);
              if(chosen!=null){await c.add(chosen);widget.onAdded();}
            }catch(e){c.report(e);}
          },child:Row(children:[
            if(item.json['image_url'] case final String url)
              SizedBox(width:AppComponentSize.large.of(context),height:AppComponentSize.large.of(context),
                child:Image.network(url,fit:BoxFit.cover,errorBuilder:(_,_,_)=>const SizedBox.shrink())),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              AppText.raw(item.title,type:AppTextType.titleMedium,maxLines:2),
              AppText.raw(item.details,maxLines:2),
              Row(children:[const AppText(PosKeys.stock),AppText.raw(' ${item.available}')]),
              if(item.available.sign<=0&&c.can('inventory.view_other_branches'))
                AppButton(PosKeys.otherBranches,onPressed:()=>showOtherBranches(context,c,item),variant:AppButtonVariant.text),
            ])),
            if(item.price case final price?)posMoney(c,price)
            else const AppText(PosKeys.noPrice),
          ])));
      })),
  ]);
}
