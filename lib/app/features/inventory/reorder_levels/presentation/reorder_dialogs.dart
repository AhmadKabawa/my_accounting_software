import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/reorder_level.dart';
import 'reorder_cubit.dart';
import 'reorder_keys.dart';

Future<void> bulkFill(BuildContext context,ReorderCubit cubit,List<ReorderLevel> rows) async {
  final warehouse=cubit.warehouse;
  final value=await showAppFormDialog<({String min,String order})>(context,(_)=>const _BulkDialog());
  if(value==null||cubit.isClosed||warehouse!=cubit.warehouse||!cubit.canWrite)return;
  cubit.bulk(rows,value.min,value.order);
}
class _BulkDialog extends StatefulWidget {
  const _BulkDialog();
  @override
  State<_BulkDialog> createState()=>_BulkDialogState();
}
class _BulkDialogState extends State<_BulkDialog>{
  final min=TextEditingController(),order=TextEditingController();
  bool get valid=>LevelInput(min.text).valid&&LevelInput(order.text).valid&&
    (!LevelInput(min.text).empty||LevelInput(order.text).empty);
  @override
  void dispose(){min.dispose();order.dispose();super.dispose();}
  @override
  Widget build(BuildContext context)=>AppFormDialog(titleKey:ReorderKeys.fill,saveLabelKey:ReorderKeys.stage,
    requireDirtyToSave:false,saveEnabled:valid,onSave:()async{
      Navigator.of(context).pop((min:min.text,order:order.text));
    },
    child:Column(mainAxisSize:MainAxisSize.min,spacing:context.ui.spacing.md,children:[
      AppTextField(controller:min,labelKey:ReorderKeys.minimum,keyboardType:const TextInputType.numberWithOptions(decimal:true),
        onChanged:(_)=>setState((){})),
      AppTextField(controller:order,labelKey:ReorderKeys.reorder,keyboardType:const TextInputType.numberWithOptions(decimal:true),
        onChanged:(_)=>setState((){})),
      if(!valid)const InlineBanner(messageKey:ReorderKeys.invalid,variant:InlineBannerVariant.error),
    ]));
}

Future<void> copyLevels(BuildContext context,ReorderCubit cubit) async {
  if(cubit.draft.dirty||cubit.draft.busy||!cubit.canCopyWarehouseLevels)return;
  final target=cubit.warehouse;
  final choice=await showAppFormDialog<({int source,bool replace})>(context,(_)=>_CopyDialog(cubit:cubit));
  if(choice==null||!context.mounted||cubit.isClosed||cubit.warehouse!=target||cubit.draft.dirty)return;
  cubit.draft.setBusy(true);
  try{
    final result=await cubit.copyPreview(choice.source,replace:choice.replace);
    if(!context.mounted||cubit.isClosed)return;
    final preview=result.fold((failure){cubit.messages.post(failure.messageKey,MessageType.error);return null;},(value)=>value);
    if(preview==null)return;
    final confirmed=await showConfirmDialog(context,titleKey:ReorderKeys.preview,
      messageKey:ReorderKeys.copyCounts,messageArgs:{'add':'${preview.additions}','update':'${preview.updates}'},
      confirmLabelKey:ReorderKeys.stage);
    if(!confirmed||cubit.isClosed||target!=cubit.warehouse||!cubit.canWrite)return;
    cubit.draft.setBusy(false);
    cubit.draft.stage(preview.edits);
  }finally{if(!cubit.isClosed&&cubit.draft.busy)cubit.draft.setBusy(false);}
}

class _CopyDialog extends StatefulWidget {
  const _CopyDialog({required this.cubit});
  final ReorderCubit cubit;
  @override
  State<_CopyDialog> createState()=>_CopyDialogState();
}
class _CopyDialogState extends State<_CopyDialog> {
  int? source;
  bool replace=false;
  @override
  Widget build(BuildContext context)=>AppFormDialog(titleKey:ReorderKeys.copy,saveLabelKey:ReorderKeys.preview,
    requireDirtyToSave:false,saveEnabled:source!=null,onSave:()async{
      if(source!=null)Navigator.of(context).pop((source:source!,replace:replace));
    },
    child:Column(mainAxisSize:MainAxisSize.min,spacing:context.ui.spacing.md,children:[
      CoreEntityPickerField<int>(label:ReorderKeys.source.tr(context:context),isRequired:true,clearable:false,
        selected:source==null?[]:[source!],options:[
          for(final w in widget.cubit.scope.warehouses)
            if(w.id!=widget.cubit.warehouse)AppEntityOption(value:w.id,label:w.name,code:w.code),
        ],onChanged:(v)=>setState(()=>source=v.firstOrNull)),
      CoreEntityPickerField<bool>(label:ReorderKeys.mode.tr(context:context),selected:[replace],clearable:false,
        options:[AppEntityOption(value:false,label:ReorderKeys.missingOnly.tr(context:context)),
          AppEntityOption(value:true,label:ReorderKeys.replace.tr(context:context))],
        onChanged:(v)=>setState(()=>replace=v.firstOrNull??false)),
    ]));
}
