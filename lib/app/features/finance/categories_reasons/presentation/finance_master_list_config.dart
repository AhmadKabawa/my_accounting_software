import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/dialogs/finance_master_editor.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

CrudListConfig<FinanceMasterRow,FinanceMasterQuery,FinanceMasterCubit,PagedMutationKind> config(FinanceMasterCubit Function() createCubit)=>CrudListConfig(
 screenId:'finance.categories-reasons',titleKey:FinanceMasterKeys.title,manageAccess:Permission.anyOf([Permissions.finance.manage,Permissions.accounting.manage]),
 searchHintKey:FinanceMasterKeys.search,addLabelKey:FinanceMasterKeys.add,createCubit:createCubit,rowId:(r)=>r.id,itemLabel:(r)=>r.name,
 sort:CrudSortConfig(options:[FilterBarSortOption(key:'name',label:FinanceMasterKeys.name),FilterBarSortOption(key:'code',label:FinanceMasterKeys.code)],
 current:(q)=>[for(final s in q.sort.criteria)FilterBarSort(s.field.name,s.ascending)],tableKey:(q)=>q.sort.criteria.first.field.name,tableAscending:(q)=>q.sort.criteria.first.ascending,
 apply:(c,s)=>c.setQuery(c.state.query.copyWith(page:1,sort:SortCriteria.of([for(final x in s)SortCriterion(FinanceMasterSort.values.byName(x.key),x.ascending?SortDirection.ascending:SortDirection.descending)]))),
 applyTable:(c,s)=>c.setQuery(c.state.query.copyWith(page:1,sort:SortCriteria.single(FinanceMasterSort.values.byName(s.key),direction:s.ascending?SortDirection.ascending:SortDirection.descending)))),
 filterControls:(s)=>[Builder(builder:(context)=>Wrap(spacing:context.ui.spacing.sm, runSpacing:context.ui.spacing.sm, children:[
 AppButton(FinanceMasterKeys.expenseCategories,variant:s.state.query.kind==FinanceMasterKind.expenseCategory?AppButtonVariant.primary:AppButtonVariant.outlined,onPressed:()=>s.cubit.setKind(FinanceMasterKind.expenseCategory)),
 AppButton(FinanceMasterKeys.paymentReasons,variant:s.state.query.kind==FinanceMasterKind.paymentReason?AppButtonVariant.primary:AppButtonVariant.outlined,onPressed:()=>s.cubit.setKind(FinanceMasterKind.paymentReason))]))],
 activeFilters:(_)=>const [],breadcrumb:(_)=>const SizedBox.shrink(),onAdd:(ctx)=>edit(ctx,ctx.read<FinanceMasterCubit>()),
 capabilities:const CrudCapabilities(duplicate:false,bulkSelection:false,showRowActions:false),viewModes:const [AppViewMode.cards,AppViewMode.table],onPageSizeChanged:(c,n)=>c.setQuery(c.state.query.copyWith(page:1,pageSize:n)),
 dataSection:(d)=>CrudDataSection<FinanceMasterRow,FinanceMasterQuery,FinanceMasterCubit>(data:d,labels:const CrudLabels(edit:FinanceMasterKeys.edit),icon:AppIcons.cash,emptyTitleKey:FinanceMasterKeys.empty,emptyDescriptionKey:FinanceMasterKeys.emptyDescription,noResultsTitleKey:FinanceMasterKeys.noResults,noResultsDescriptionKey:FinanceMasterKeys.emptyDescription,
 columns:[DataTableColumn<FinanceMasterRow>(labelKey:FinanceMasterKeys.name,sortKey:'name',priority:DataTableColumnPriority.primary,cellBuilder:(_,r)=>AppText.raw(r.name)),
 DataTableColumn<FinanceMasterRow>(labelKey:FinanceMasterKeys.code,sortKey:'code',cellBuilder:(_,r)=>AppText.raw(r.code??FinanceMasterKeys.notSet.tr())),
 if(d.query.kind==FinanceMasterKind.paymentReason)DataTableColumn<FinanceMasterRow>(labelKey:FinanceMasterKeys.appliesTo,cellBuilder:(_,r)=>AppText(financeMasterValueKey(r.appliesTo))),
 if(d.query.kind==FinanceMasterKind.paymentReason)DataTableColumn<FinanceMasterRow>(labelKey:FinanceMasterKeys.paymentType,cellBuilder:(_,r)=>AppText(financeMasterValueKey(r.paymentType))),
 DataTableColumn<FinanceMasterRow>(labelKey:FinanceMasterKeys.glAccount,cellBuilder:(_,r)=>AppText.raw(r.glCode??FinanceMasterKeys.notSet.tr()))],
 cardBuilder:(_,r)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[AppText.raw(r.name),AppText.raw(r.code??FinanceMasterKeys.notSet.tr()),if(r.appliesTo!=null)AppText(financeMasterValueKey(r.appliesTo)),if(r.paymentType!=null)AppText(financeMasterValueKey(r.paymentType)),AppText.raw(r.glCode??FinanceMasterKeys.notSet.tr()),AppBadge(label:r.active?FinanceMasterKeys.active:FinanceMasterKeys.inactive)]),
 extraRowActions:(ctx,r)=>d.cubit.canManage?[AppRowAction(icon:AppIcons.edit,labelKey:FinanceMasterKeys.edit,onPressed:()=>edit(ctx,d.cubit,r)),AppRowAction(icon:r.active?AppIcons.close:AppIcons.check,labelKey:r.active?FinanceMasterKeys.deactivate:FinanceMasterKeys.activate,onPressed:()=>toggle(ctx,d.cubit,r))]:[]));
Future<void> edit(BuildContext ctx,FinanceMasterCubit c,[FinanceMasterRow? r])async{if(!c.canManage)return;await showAppFormDialog<FinanceMasterRow>(ctx,(_)=>FinanceMasterEditor(cubit:c,original:r));}
Future<void> toggle(BuildContext ctx,FinanceMasterCubit c,FinanceMasterRow r) async { await showConfirmDialog(ctx,titleKey:r.active?FinanceMasterKeys.deactivate:FinanceMasterKeys.activate,messageKey:FinanceMasterKeys.confirmStatus,severity:ConfirmDialogSeverity.warning,onConfirm:()async=>(await c.toggle(r)).fold((f)=>f.messageKey,(_)=>null)); }
