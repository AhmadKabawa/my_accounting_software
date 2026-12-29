import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/contracts/purchasing/purchase_proposal.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import '../data/reorder_repository.dart';
import '../domain/reorder_level.dart';
import '../domain/reorder_query.dart';
import 'reorder_cubit.dart';
import 'reorder_draft.dart';
import 'reorder_keys.dart';
import 'reorder_list_config.dart';

class ReorderPage extends StatelessWidget{
  const ReorderPage({super.key,required this.repository,required this.access,required this.messages,
    required this.launcher,this.contextWarehouse,this.contextProduct});
  final ReorderRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  final PurchaseProposalLauncher launcher;
  final int? contextWarehouse,contextProduct;
  @override
  Widget build(BuildContext context)=>BlocBuilder<AccessCubit,AccessState>(bloc:access,builder:(_,state){
    final scope=ReorderScope(state.isReady?state.snapshot:null);
    if(!scope.can(ReorderScope.read))return DetailPageTemplate(titleKey:ReorderKeys.title,sections:const [],
      state:state.isReady?AppPageState.error:AppPageState.loading,errorKey:ErrorKeys.permission,onRetry:access.retry);
    return BlocProvider.value(value:access,child:_ReadyPage(key:ValueKey((state.snapshot,state.selectedBranchId,contextWarehouse,contextProduct)),
      repository:repository,access:access,messages:messages,launcher:launcher,
      contextWarehouse:contextWarehouse,contextProduct:contextProduct));
  });
}
class _ReadyPage extends StatefulWidget {
  const _ReadyPage({super.key,required this.repository,required this.access,required this.messages,
    required this.launcher,this.contextWarehouse,this.contextProduct});
  final ReorderRepository repository;
  final AccessCubit access;
  final FlashMessages messages;
  final PurchaseProposalLauncher launcher;
  final int? contextWarehouse,contextProduct;
  @override
  State<_ReadyPage> createState()=>_ReadyPageState();
}
class _ReadyPageState extends State<_ReadyPage>{
  final draft=ReorderDraft();
  late final _warehouse=widget.repository.defaultWarehouse(
    ReorderScope(widget.access.state.snapshot),widget.access.state.selectedBranchId,widget.contextWarehouse);
  ReorderCubit? _cubit;
  UnsavedChangesGuard? _guard;
  int? _branch;
  bool _confirming=false;
  bool _registered=false;
  @override
  void initState(){super.initState();draft.addListener(_syncGuard);}
  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    final scope=UnsavedChangesGuardScope.maybeOf(context);
    if(_guard!=scope?.guard||_branch!=scope?.activeBranchIndex){
      _guard?.unregister(this);_registered=false;
      _guard=scope?.guard;_branch=scope?.activeBranchIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted)_syncGuard();});
    }
  }
  void _syncGuard(){
    final dirty=draft.dirty||draft.busy;
    if(_guard==null||dirty==_registered)return;
    _registered=dirty;
    _guard!.updateForm(key:this,branchIndex:_branch!,dirty:dirty,confirm:_confirmDiscard,discard:draft.discard);
  }
  Future<bool> _confirmDiscard()async{
    if(draft.busy||_confirming)return false;
    if(!draft.dirty)return true;
    _confirming=true;
    try{return await showConfirmDialog(context,titleKey:ReorderKeys.discard,messageKey:ReorderKeys.discardMessage,
      severity:ConfirmDialogSeverity.warning);}finally{_confirming=false;}
  }
  @override
  void dispose(){
    _guard?.unregister(this);draft.removeListener(_syncGuard);draft.dispose();super.dispose();
  }
  Future<void> _save(ReorderCubit cubit)async{
    if(draft.busy||!draft.valid||!cubit.canWrite)return;
    final deletes=draft.edits.where((e)=>e.deletes).length;
    if(deletes>0){
      final accepted=await showConfirmDialog(context,titleKey:CommonKeys.save,messageKey:ReorderKeys.confirmDelete,
        messageArgs:{'count':'$deletes'},severity:ConfirmDialogSeverity.warning);
      if(!accepted||!mounted)return;
    }
    await cubit.save();
  }
  @override
  Widget build(BuildContext context)=>FutureBuilder<int?>(future:_warehouse,builder:(context,snapshot){
    if(snapshot.connectionState==ConnectionState.waiting)return const DetailPageTemplate(
      titleKey:ReorderKeys.title,sections:[],state:AppPageState.loading);
    final cubit=_cubit??=ReorderCubit(widget.repository,widget.access,widget.messages,draft,snapshot.data,
      product:widget.contextProduct);
    final editDevice=reorderEditingDevice(context);
    return Column(children:[
      Expanded(child:CrudListScreen<ReorderLevel,ReorderQuery,ReorderCubit,PagedMutationKind>(
        config:reorderListConfig(cubit,widget.launcher,editDevice:editDevice))),
      ListenableBuilder(listenable:draft,builder:(context,_) {
        if(!draft.dirty&&!draft.busy)return const SizedBox.shrink();
        return AppCard(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,
          spacing:context.ui.spacing.sm,children:[
            if(!draft.valid)const InlineBanner(messageKey:ReorderKeys.invalid,variant:InlineBannerVariant.error),
            Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,
              spacing:context.ui.spacing.md,runSpacing:context.ui.spacing.sm,children:[
              Row(mainAxisSize:MainAxisSize.min,spacing:context.ui.spacing.xs,children:[
                AppText.raw('${draft.edits.length}'),const AppText(ReorderKeys.dirty),
              ]),
              AppButton(CommonKeys.save,isLoading:draft.busy,onPressed:!editDevice||draft.busy||!draft.valid||!cubit.canWrite?null:()=>_save(cubit)),
              AppButton(ReorderKeys.discard,variant:AppButtonVariant.outlined,onPressed:draft.busy?null:()async{
                if(await _confirmDiscard()&&mounted)draft.discard();
              }),
            ]),
          ]));
      }),
    ]);
  });
}
