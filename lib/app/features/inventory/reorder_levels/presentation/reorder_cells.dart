import 'package:flutter/material.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../domain/reorder_level.dart';
import 'reorder_cubit.dart';
import 'reorder_keys.dart';

Widget reorderQuantity(Decimal? value)=>value==null?const AppText(CommonKeys.noValue):AppText.raw(value.toString());

class ReorderCell extends StatefulWidget {
  const ReorderCell({super.key,required this.cubit,required this.row,required this.minimum,required this.editable});
  final ReorderCubit cubit;
  final ReorderLevel row;
  final bool minimum,editable;
  @override
  State<ReorderCell> createState()=>_ReorderCellState();
}
class _ReorderCellState extends State<ReorderCell>{
  late final _controller=TextEditingController(text:_text);
  LevelEdit? get _edit=>widget.cubit.draft.of(widget.row.variantId);
  String get _original=>(widget.minimum?widget.row.minimum:widget.row.reorder)?.toString()??'';
  String get _text=>_edit==null?_original:(widget.minimum?_edit!.minText:_edit!.reorderText);
  @override
  void initState(){super.initState();widget.cubit.draft.addListener(_sync);}
  @override
  void didUpdateWidget(covariant ReorderCell oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.cubit!=widget.cubit){oldWidget.cubit.draft.removeListener(_sync);widget.cubit.draft.addListener(_sync);}
    _syncText();
  }
  void _syncText(){
    if(_controller.text!=_text)_controller.value=TextEditingValue(text:_text,selection:TextSelection.collapsed(offset:_text.length));
  }
  void _sync(){if(mounted){_syncText();setState((){});}}
  @override
  void dispose(){widget.cubit.draft.removeListener(_sync);_controller.dispose();super.dispose();}
  @override
  Widget build(BuildContext context){
    final label=widget.minimum?ReorderKeys.minimum:ReorderKeys.reorder;
    final changed=_text!=_original;
    if(!widget.editable)return reorderQuantity(widget.minimum?widget.row.minimum:widget.row.reorder);
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,
      spacing:context.ui.spacing.xs,children:[
      AppTextField(controller:_controller,labelKey:label,hideLabel:true,enabled:!widget.cubit.draft.busy,
        keyboardType:const TextInputType.numberWithOptions(decimal:true),
        textDirection:TextDirection.ltr,onSubmitted:()=>FocusScope.of(context).nextFocus(),
        onChanged:(v)=>widget.cubit.edit(widget.row,minimum:widget.minimum?v:null,reorder:widget.minimum?null:v)),
      if(changed) const AppBadge(label:ReorderKeys.changed,tone:AppBadgeTone.info),
    ]);
  }
}
