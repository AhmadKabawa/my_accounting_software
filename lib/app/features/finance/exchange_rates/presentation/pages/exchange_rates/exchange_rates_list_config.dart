import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/validation/app_validator.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/presentation/localization/finance_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rates_list_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/latest_rates_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_launcher.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/widgets/latest_rates_summary.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

const _labels=CrudLabels(edit:ExchangeRatesKeys.add);
CrudListConfig<ExchangeRate,ExchangeRateListQuery,ExchangeRatesListCubit,ExchangeRatesListEffect> get exchangeRatesListConfig=>CrudListConfig(
 screenId:'finance.exchangeRates',titleKey:ExchangeRatesKeys.title,manageAccess:Permission.anyOf([Permissions.fxRates.manage,Permissions.fxRates.manual]),searchHintKey:ExchangeRatesKeys.search,addLabelKey:ExchangeRatesKeys.add,createCubit:()=>sl<ExchangeRatesListCubit>(),rowId:(r)=>r.id,itemLabel:(r)=>'${r.fromCurrencyId}→${r.toCurrencyId}',
 sort:CrudSortConfig<ExchangeRateListQuery,ExchangeRatesListCubit>(
  options:const [FilterBarSortOption(key:'rateDate',label:ExchangeRatesKeys.date),FilterBarSortOption(key:'rate',label:ExchangeRatesKeys.rate)],
  current:(q)=>[FilterBarSort(q.sortField.name,q.sortAscending)],tableKey:(q)=>q.sortField.name,tableAscending:(q)=>q.sortAscending,
  apply:(c,s){if(s.isNotEmpty)c.setSort(_sortField(s.first.key),s.first.ascending);},
  applyTable:(c,s)=>c.setSort(_sortField(s.key),s.ascending),
 ),
 filterControls:(slot)=>[
  BlocBuilder<CurrencyOptionsCubit,CurrencyOptionsState>(builder:(context,state)=>Column(children:[
   CoreEntityPickerField<int>(label:ExchangeRatesKeys.from.tr(context:context),options:[for(final c in state.options)AppEntityOption(value:c.id,label:'${c.code} — ${c.name}')],selected:slot.state.query.fromCurrencyId==null?const []:[slot.state.query.fromCurrencyId!],isLoading:state.loading,loadError:state.error==null?null:ExchangeRatesKeys.currenciesLoadError.tr(context:context),onRetry:()=>context.read<CurrencyOptionsCubit>().load(),onChanged:(v)=>slot.cubit.setFrom(v.isEmpty?null:v.first)),
   CoreEntityPickerField<int>(label:ExchangeRatesKeys.to.tr(context:context),options:[for(final c in state.options)AppEntityOption(value:c.id,label:'${c.code} — ${c.name}')],selected:slot.state.query.toCurrencyId==null?const []:[slot.state.query.toCurrencyId!],isLoading:state.loading,loadError:state.error==null?null:ExchangeRatesKeys.currenciesLoadError.tr(context:context),onRetry:()=>context.read<CurrencyOptionsCubit>().load(),onChanged:(v)=>slot.cubit.setTo(v.isEmpty?null:v.first)),
  ])),
  SearchableDropdown<ExchangeRateSourceFilter>(options:const [ExchangeRateSourceFilter.manual,ExchangeRateSourceFilter.system,ExchangeRateSourceFilter.bank,ExchangeRateSourceFilter.market],labelKey:ExchangeRatesKeys.source,optionLabel:(v)=>_sourceLabel(v).tr(context:slot.context),value:slot.state.query.source==ExchangeRateSourceFilter.all?null:slot.state.query.source,allOptionLabel:ExchangeRatesKeys.allSources,mode:SearchableDropdownMode.panel,onChanged:(v)=>slot.cubit.setSource(v??ExchangeRateSourceFilter.all)),
  SearchableDropdown<ExchangeRateApprovalFilter>(options:const [ExchangeRateApprovalFilter.approved,ExchangeRateApprovalFilter.pending],labelKey:ExchangeRatesKeys.approved,optionLabel:(v)=>(v==ExchangeRateApprovalFilter.approved?ExchangeRatesKeys.approved:ExchangeRatesKeys.pending).tr(context:slot.context),value:slot.state.query.approval==ExchangeRateApprovalFilter.all?null:slot.state.query.approval,allOptionLabel:ExchangeRatesKeys.allApproval,mode:SearchableDropdownMode.panel,onChanged:(v)=>slot.cubit.setApproval(v??ExchangeRateApprovalFilter.all)),
  AppDatePickerField(label:ExchangeRatesKeys.dateFrom,value:slot.state.query.dateFrom,onChanged:slot.cubit.setDateFrom,clearable:true),
  AppDatePickerField(label:ExchangeRatesKeys.dateTo,value:slot.state.query.dateTo,onChanged:slot.cubit.setDateTo,clearable:true),
  if(_dateRangeError(slot)!=null)AppText.raw(_dateRangeError(slot)!),
 ],
 activeFilters:(slot)=>[
  if(slot.state.query.search.isNotEmpty)FilterBarFilter(id:FilterBar.searchFilterId,label:ExchangeRatesKeys.search,value:slot.state.query.search,onRemove:()=>slot.cubit.searchChanged('')),
  if(slot.state.query.fromCurrencyId!=null)FilterBarFilter(id:'from',label:ExchangeRatesKeys.from,value:_currencyLabel(slot,slot.state.query.fromCurrencyId!),onRemove:()=>slot.cubit.setFrom(null)),
  if(slot.state.query.toCurrencyId!=null)FilterBarFilter(id:'to',label:ExchangeRatesKeys.to,value:_currencyLabel(slot,slot.state.query.toCurrencyId!),onRemove:()=>slot.cubit.setTo(null)),
  if(slot.state.query.source!=ExchangeRateSourceFilter.all)FilterBarFilter(id:'source',label:ExchangeRatesKeys.source,value:_sourceLabel(slot.state.query.source).tr(context:slot.context),onRemove:()=>slot.cubit.setSource(ExchangeRateSourceFilter.all)),
  if(slot.state.query.approval!=ExchangeRateApprovalFilter.all)FilterBarFilter(id:'approval',label:ExchangeRatesKeys.approved,value:(slot.state.query.approval==ExchangeRateApprovalFilter.approved?ExchangeRatesKeys.approved:ExchangeRatesKeys.pending).tr(context:slot.context),onRemove:()=>slot.cubit.setApproval(ExchangeRateApprovalFilter.all)),
  if(slot.state.query.dateFrom!=null)FilterBarFilter(id:'dateFrom',label:ExchangeRatesKeys.dateFrom,value:_dateLabel(slot.state.query.dateFrom!),onRemove:()=>slot.cubit.setDateFrom(null)),
  if(slot.state.query.dateTo!=null)FilterBarFilter(id:'dateTo',label:ExchangeRatesKeys.dateTo,value:_dateLabel(slot.state.query.dateTo!),onRemove:()=>slot.cubit.setDateTo(null)),
 ],
 breadcrumb:(context)=>AppBreadcrumb(items:[AppBreadcrumbItem(label:FinanceKeys.title,onTap:()=>context.go('/finance/currencies')),const AppBreadcrumbItem(label:ExchangeRatesKeys.title)]),
 capabilities:const CrudCapabilities(showAddAction:true,showRowActions:false,duplicate:false,bulkSelection:false),
 flows:CrudFlowsConfig<ExchangeRate,ExchangeRatesListCubit>(showEditor:(context,{item,duplicate=false}) async {final id=await showExchangeRateEditor(context,seed:item,duplicate:duplicate);return id!=null;},onSaved:(c,{required isNew})=>c.onSaved(),itemLabel:(r)=>'${r.fromCurrencyId}→${r.toCurrencyId}',labels:_labels),
 extraToolbarActions:(slot){final access=slot.context.read<AccessCubit>();if(!access.can(Permissions.fxRates.manage)&&!access.can(Permissions.fxRates.manual))return const [];return [AppButton(ExchangeRatesKeys.add,icon:AppIcons.add,onPressed:()=>_openNewRate(slot.context))];},
 headerExtras:(slot)=>const [LatestRatesSummary()],
 onMutated:(context)=>context.read<LatestRatesCubit>().load(),
 isMutationEffect:(e)=>true,
 dataSection:(data)=>CrudDataSection<ExchangeRate,ExchangeRateListQuery,ExchangeRatesListCubit>(
  data:data,labels:_labels,icon:AppIcons.trendUp,emptyTitleKey:ExchangeRatesKeys.empty,emptyDescriptionKey:ExchangeRatesKeys.emptyDescription,noResultsTitleKey:ExchangeRatesKeys.noResults,noResultsDescriptionKey:ExchangeRatesKeys.noResultsDescription,
  columns:[
   DataTableColumn(labelKey:ExchangeRatesKeys.from,priority:DataTableColumnPriority.primary,cellBuilder:(ctx,r)=>AppText.raw(_currencyCode(ctx,r.fromCurrencyId))),
   DataTableColumn(labelKey:ExchangeRatesKeys.to,priority:DataTableColumnPriority.primary,cellBuilder:(ctx,r)=>AppText.raw(_currencyCode(ctx,r.toCurrencyId))),
   DataTableColumn(labelKey:ExchangeRatesKeys.rate,sortKey:'rate',numeric:true,cellBuilder:(ctx,r)=>Column(crossAxisAlignment:CrossAxisAlignment.end,children:[AppText.raw(r.rate),AppText.raw('1 ${_currencyCode(ctx,r.fromCurrencyId)} = ${r.rate} ${_currencyCode(ctx,r.toCurrencyId)}')])),
   DataTableColumn(labelKey:ExchangeRatesKeys.date,sortKey:'rateDate',cellBuilder:(ctx,r)=>AppDateText(value:r.rateDate,dateOnly:true)),
   DataTableColumn(labelKey:ExchangeRatesKeys.source,cellBuilder:(ctx,r)=>AppBadge(label:_sourceKey(r.source),tone:_sourceTone(r.source))),
   DataTableColumn(labelKey:ExchangeRatesKeys.approved,cellBuilder:(ctx,r)=>AppBadge(label:r.isApproved?ExchangeRatesKeys.approved:ExchangeRatesKeys.pending,tone:r.isApproved?AppBadgeTone.success:AppBadgeTone.warning)),
   DataTableColumn(labelKey:ExchangeRatesKeys.note,cellBuilder:(ctx,r)=>r.note==null||r.note!.isEmpty?const AppText(CommonKeys.noValue):AppText.raw(r.note!,maxLines:2)),
   DataTableColumn(labelKey:ExchangeRatesKeys.createdBy,cellBuilder:(ctx,r)=>_createdBy(ctx,r)),
  ],
  extraRowActions:(context,r){
   final cubit=context.read<ExchangeRatesListCubit>();
   final access=context.read<AccessCubit>();
   final canManage=access.can(Permissions.fxRates.manage);
   final canManual=access.can(Permissions.fxRates.manual);
   if(!canManage&&!canManual)return const [];
   final options=context.read<CurrencyOptionsCubit>().state;
   final from=options.byId(r.fromCurrencyId),to=options.byId(r.toCurrencyId);
   final allowedSimilar=r.source=='manual'?canManual:canManage;
   final canCopy=allowedSimilar&&from?.isActive==true&&to?.isActive==true;
   return [
    if(!r.isApproved)AppRowAction(icon:AppIcons.check,labelKey:ExchangeRatesKeys.approve,onPressed:canManage?() async {final confirmed=await showConfirmDialog(context,titleKey:ExchangeRatesKeys.approveTitle,messageKey:ExchangeRatesKeys.approveMessage);if(!confirmed||!context.mounted)return;await cubit.approve(r);}:null,disabledReasonKey:ExchangeRatesKeys.managePermission),
    if(r.isApproved)AppRowAction(icon:AppIcons.block,labelKey:ExchangeRatesKeys.stop,onPressed:canManage?() async {final confirmed=await showConfirmDialog(context,titleKey:ExchangeRatesKeys.stopTitle,messageKey:ExchangeRatesKeys.stopMessage);if(!confirmed||!context.mounted)return;await cubit.stop(r);}:null,disabledReasonKey:ExchangeRatesKeys.managePermission),
    AppRowAction(icon:AppIcons.copy,labelKey:ExchangeRatesKeys.similar,onPressed:canCopy?(){_openSimilarRate(context,r);}:null,disabledReasonKey:!allowedSimilar?(r.source=='manual'?ExchangeRatesKeys.manualPermission:ExchangeRatesKeys.managePermission):ExchangeRatesKeys.activeCurrencies),
   ];
  },
  cardBuilder:(ctx,r)=>Padding(padding:EdgeInsets.all(AppSpacing.md.of(ctx)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   AppText.raw('1 ${_currencyCode(ctx,r.fromCurrencyId)} = ${r.rate} ${_currencyCode(ctx,r.toCurrencyId)}',weight:FontWeight.w600),
   AppDateText(value:r.rateDate,dateOnly:true),AppBadge(label:_sourceKey(r.source),tone:_sourceTone(r.source)),
   AppBadge(label:r.isApproved?ExchangeRatesKeys.approved:ExchangeRatesKeys.pending,tone:r.isApproved?AppBadgeTone.success:AppBadgeTone.warning),
   r.note==null?const AppText(CommonKeys.noValue):AppText.raw(r.note!),
  ])),
 ),
 viewModes:const [AppViewMode.table,AppViewMode.cards],
);
ExchangeRateSortField _sortField(String key)=>key=='rate'?ExchangeRateSortField.rate:ExchangeRateSortField.rateDate;
AppKey _sourceLabel(ExchangeRateSourceFilter v)=>switch(v){ExchangeRateSourceFilter.manual=>ExchangeRatesKeys.manual,ExchangeRateSourceFilter.system=>ExchangeRatesKeys.system,ExchangeRateSourceFilter.bank=>ExchangeRatesKeys.bank,ExchangeRateSourceFilter.market=>ExchangeRatesKeys.market,ExchangeRateSourceFilter.all=>ExchangeRatesKeys.allSources};
AppKey _sourceKey(String s)=>switch(s){'manual'=>ExchangeRatesKeys.manual,'system'=>ExchangeRatesKeys.system,'bank'=>ExchangeRatesKeys.bank,'market'=>ExchangeRatesKeys.market,_=>ExchangeRatesKeys.system};
AppBadgeTone _sourceTone(String s)=>switch(s){'manual'=>AppBadgeTone.info,'system'=>AppBadgeTone.neutral,'bank'=>AppBadgeTone.success,'market'=>AppBadgeTone.warning,_=>AppBadgeTone.neutral};
String _currencyCode(BuildContext c,int id)=>c.read<CurrencyOptionsCubit>().state.byId(id)?.code??id.toString();
String _currencyLabel(CrudSlotContext<ExchangeRate,ExchangeRateListQuery,ExchangeRatesListCubit> slot,int id)=>slot.context.read<CurrencyOptionsCubit>().state.byId(id)?.code??id.toString();
String? _dateRangeError(CrudSlotContext<ExchangeRate,ExchangeRateListQuery,ExchangeRatesListCubit> slot)=>AppValidator.validateDateRange(start:slot.state.query.dateFrom,end:slot.state.query.dateTo);
String _dateLabel(DateTime d)=>d.toIso8601String().substring(0,10);
Widget _createdBy(BuildContext context,ExchangeRate r){final id=r.createdBy;if(id==null||id.isEmpty)return const AppText(CommonKeys.noValue);return AppText.raw(id.length>8?id.substring(0,8):id);}

Future<void> _openSimilarRate(BuildContext context,ExchangeRate rate) async {
 final saved=await showExchangeRateEditor(context,seed:rate,duplicate:true);
 if(!context.mounted||saved==null)return;
 await context.read<ExchangeRatesListCubit>().onSaved();
 await context.read<LatestRatesCubit>().load();
}
