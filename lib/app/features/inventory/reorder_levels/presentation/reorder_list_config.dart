import "package:accounting_software/app/core/access/permission.dart";
import 'package:accounting_software/app/core/platform/platform_capabilities.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/contracts/purchasing/purchase_proposal.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';

import '../domain/reorder_level.dart';
import '../domain/reorder_query.dart';
import 'reorder_cells.dart';
import 'reorder_cubit.dart';
import 'reorder_dialogs.dart';
import 'reorder_filters.dart';
import 'reorder_keys.dart';

typedef ReorderSlot=CrudSlotContext<ReorderLevel,ReorderQuery,ReorderCubit>;
bool reorderEditingDevice(BuildContext context) =>
    !context.ui.screen.isMobile && PlatformCapabilities.supportsDesktopEditing;

CrudListConfig<ReorderLevel,ReorderQuery,ReorderCubit,PagedMutationKind> reorderListConfig(
  ReorderCubit cubit,PurchaseProposalLauncher launcher,{required bool editDevice})=>CrudListConfig(
  screenId:'inventory.reorderLevels',titleKey:ReorderKeys.title,manageAccess:ReorderScope.selection,
  searchHintKey:ReorderKeys.search,addLabelKey:ReorderKeys.title,createCubit:()=>cubit,
  rowId:(r)=>r.variantId,itemLabel:(r)=>r.product,
  capabilities:CrudCapabilities(showAddAction:false,showRowActions:false,duplicate:false,bulkSelection:editDevice),
  viewModes:const [AppViewMode.table,AppViewMode.cards],
  breadcrumb:(_)=>const AppBreadcrumb(items:[AppBreadcrumbItem(label:ReorderKeys.title)]),
  headerExtras:(s)=>[if(!editDevice)const InlineBanner(messageKey:ReorderKeys.readOnly)],
  statsBuilder:_stats,
  filterControls:(s)=>reorderFilters(s.cubit,s.state.query),
  activeFilters:(s)=>reorderChips(s.context,s.cubit,s.state.query),
  extraToolbarActions:(s)=>[
    if(editDevice&&s.cubit.canCopyWarehouseLevels)
      ListenableBuilder(listenable:s.cubit.draft,builder:(context,_)=>AppButton(ReorderKeys.copy,
        icon:AppIcons.copy,variant:AppButtonVariant.outlined,
        onPressed:s.cubit.draft.dirty||s.cubit.draft.busy||s.cubit.scope.warehouses.length<2?null:()=>copyLevels(context,s.cubit))),
  ],
  extraBulkActions:(s,rows)=>[
    if(editDevice&&s.cubit.canWrite)
      BulkAction(labelKey:ReorderKeys.fill,icon:AppIcons.edit,permission:ReorderScope.manage,
        enabled:s.cubit.currentRows&&!s.cubit.draft.busy,
        onRun:()=>bulkFill(s.context,s.cubit,rows)),
    if(editDevice&&s.cubit.canPurchase)
      BulkAction(labelKey:ReorderKeys.createPurchase,icon:AppIcons.purchase,permission:ReorderScope.purchase,
        enabled:s.cubit.currentRows&&rows.any((row)=>row.proposedQuantity!=null),
        onRun:()=>_proposal(s,rows,launcher)),
  ],
  onPageSizeChanged:(c,size)=>c.setQuery(c.state.query.change(pageSize:size)),
  sort:CrudSortConfig(
    options:const [
      FilterBarSortOption(key:'product',label:ReorderKeys.product),
      FilterBarSortOption(key:'available',label:ReorderKeys.available),
      FilterBarSortOption(key:'shortage',label:ReorderKeys.shortage),
    ],
    maxSorts:1,current:(q)=>[FilterBarSort(q.sort.name,q.ascending)],
    tableKey:(q)=>q.sort.name,tableAscending:(q)=>q.ascending,
    apply:(c,s)=>c.setQuery(c.state.query.change(sort:s.isEmpty?ReorderSort.product:ReorderSort.values.byName(s.first.key),
      ascending:s.firstOrNull?.ascending??true)),
    applyTable:(c,s)=>c.setQuery(c.state.query.change(sort:ReorderSort.values.byName(s.key),ascending:s.ascending)),
  ),
  dataSection:(d)=>_data(d,editDevice),
);

Widget _stats(ReorderSlot s){
  final c=s.cubit;
  final q=s.state.query;
  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,spacing:s.context.ui.spacing.md,children:[
    if(q.product!=null)const AppText(ReorderKeys.productLevelScope),
    ListenableBuilder(listenable:c.draft,builder:(context,_)=>CoreEntityPickerField<int>(
      label:ReorderKeys.warehouseLevelScope.tr(context:context),isRequired:true,clearable:false,
      enabled:!c.draft.busy,
      selected:q.warehouse==null?[]:[q.warehouse!],
      options:[for(final w in c.scope.warehouses)AppEntityOption(value:w.id,label:w.name,code:w.code)],
      onChanged:(values)async{
        final id=values.firstOrNull;
        if(id==null||id==c.warehouse||c.draft.busy)return;
        if(c.draft.dirty){
          final confirmed=await showConfirmDialog(context,titleKey:ReorderKeys.warehouse,
            messageKey:ReorderKeys.discardMessage,severity:ConfirmDialogSeverity.warning);
          if(!confirmed||!context.mounted)return;
          c.draft.discard();
        }
        await c.setWarehouse(id);
      })),
    if(q.warehouse==null)const InlineBanner(messageKey:ReorderKeys.noWarehouse),
    ListQueryStats<ReorderStatus>(
      requestKey:(c,c.statsRequestKey),refreshing:s.state.isRefreshing,
      selected:q.status,onSelected:(status)=>c.setQuery(c.state.query.change(status:status,clearStatus:q.status==status)),
      items:const [
        StatItem(labelKey:ReorderKeys.configured,value:null,icon:AppIcons.checklist,filter:ReorderStatus.configured,tone:AppBadgeTone.info),
        StatItem(labelKey:ReorderKeys.low,value:null,icon:AppIcons.warning,filter:ReorderStatus.low,tone:AppBadgeTone.warning),
        StatItem(labelKey:ReorderKeys.exhausted,value:null,icon:AppIcons.warning,filter:ReorderStatus.exhausted,tone:AppBadgeTone.error),
        StatItem(labelKey:ReorderKeys.missing,value:null,icon:AppIcons.products,filter:ReorderStatus.missing,tone:AppBadgeTone.neutral),
      ],loadCounts:()=>c.stats(q),
    ),
  ]);
}

Widget _identity(ReorderLevel r)=>Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
  AppText.raw(r.product),
  if(r.color!=null||r.size!=null)AppText.raw([r.color,r.size].nonNulls.join(' / '),type:AppTextType.bodySmall),
  if(r.color==null&&r.size==null&&r.variant.isNotEmpty&&r.variant!=r.product)AppText.raw(r.variant,type:AppTextType.bodySmall),
]);

Widget _data(CrudDataContext<ReorderLevel,ReorderQuery,ReorderCubit> d,bool editDevice){
  final c=d.cubit;
  final editable=editDevice&&c.canWrite&&c.currentRows;
  Widget cell(ReorderLevel row,bool min)=>ReorderCell(
    key:ValueKey((row.warehouseId,row.variantId,min)),cubit:c,row:row,minimum:min,editable:editable);
  return CrudDataSection<ReorderLevel,ReorderQuery,ReorderCubit>(
    data:d,pinFirstColumn:true,labels:const CrudLabels(edit:ReorderKeys.editLevels),icon:AppIcons.products,
    emptyTitleKey:ReorderKeys.empty,emptyDescriptionKey:ReorderKeys.noWarehouse,
    noResultsTitleKey:ReorderKeys.noResults,noResultsDescriptionKey:ReorderKeys.clearFilters,
    columns:[
      DataTableColumn(labelKey:ReorderKeys.product,sortKey:'product',priority:DataTableColumnPriority.primary,cellBuilder:(_,r)=>_identity(r)),
      DataTableColumn(labelKey:ReorderKeys.sku,cellBuilder:(_,r)=>AppText.raw(r.sku)),
      DataTableColumn(labelKey:ReorderKeys.onHand,numeric:true,cellBuilder:(_,r)=>reorderQuantity(r.onHand)),
      DataTableColumn(labelKey:ReorderKeys.reserved,numeric:true,cellBuilder:(_,r)=>reorderQuantity(r.reserved)),
      DataTableColumn(labelKey:ReorderKeys.available,sortKey:'available',numeric:true,cellBuilder:(_,r)=>reorderQuantity(r.available)),
      DataTableColumn(labelKey:ReorderKeys.incoming,numeric:true,cellBuilder:(_,r)=>reorderQuantity(r.incoming)),
      DataTableColumn(labelKey:ReorderKeys.minimum,numeric:true,cellBuilder:(_,r)=>cell(r,true)),
      DataTableColumn(labelKey:ReorderKeys.reorder,numeric:true,cellBuilder:(_,r)=>cell(r,false)),
    ],
    cardBuilder:(context,r)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,spacing:context.ui.spacing.sm,children:[
      _identity(r),AppText.raw(r.sku),
      AppBadge(label:r.minimum==null?ReorderKeys.missing:r.below?ReorderKeys.low:ReorderKeys.sufficient,
        tone:r.minimum==null?AppBadgeTone.neutral:r.below?AppBadgeTone.warning:AppBadgeTone.success),
      Wrap(spacing:context.ui.spacing.md,runSpacing:context.ui.spacing.sm,children:[
        _measure(ReorderKeys.onHand,reorderQuantity(r.onHand)),_measure(ReorderKeys.reserved,reorderQuantity(r.reserved)),
        _measure(ReorderKeys.available,reorderQuantity(r.available)),_measure(ReorderKeys.incoming,reorderQuantity(r.incoming)),
      ]),
      Row(children:[
        Expanded(child:_measure(ReorderKeys.minimum,cell(r,true))),
        SizedBox(width:context.ui.spacing.md),
        Expanded(child:_measure(ReorderKeys.reorder,cell(r,false))),
      ]),
    ]),
  );
}
Widget _measure(ReorderKeys label,Widget value)=>Column(mainAxisSize:MainAxisSize.min,
  crossAxisAlignment:CrossAxisAlignment.start,children:[AppText(label,type:AppTextType.bodySmall),value]);

Future<void> _proposal(ReorderSlot s,List<ReorderLevel> rows,PurchaseProposalLauncher launcher)async{
  final c=s.cubit;
  final warehouse=c.warehouse;
  if(warehouse==null||!c.canPurchase||!c.currentRows||c.draft.busy)return;
  if(c.draft.dirty){c.messages.post(ReorderKeys.saveFirst,MessageType.error);return;}
  if(!c.scope.can(const Permission('costs.view'))||
    c.scope.warehouses.any((w)=>w.id==warehouse&&['DAMAGED','RETURNS'].contains(w.type))){
    c.messages.post(ReorderKeys.proposalAccess,MessageType.error);return;
  }
  final lines=[
    for(final r in rows)
      if(r.warehouseId==warehouse&&r.proposedQuantity!=null)
        PurchaseProposalLine(variantId:r.variantId,productId:r.productId,product:r.product,
          variant:r.variant,sku:r.sku,quantity:r.proposedQuantity!),
  ];
  if(lines.isEmpty){c.messages.post(ReorderKeys.proposalEmpty,MessageType.error);return;}
  await launcher(s.context,PurchaseProposal(warehouseId:warehouse,lines:lines));
}
