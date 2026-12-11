import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currencies_list_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/dialogs/currency_editor_launcher.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'package:accounting_software/app/features/finance/presentation/localization/finance_keys.dart';

const _labels=CrudLabels(edit:CurrenciesKeys.edit,activate:CurrenciesKeys.activate,deactivate:CurrenciesKeys.deactivate,deactivateConfirmationTitle:CurrenciesKeys.deactivateTitle,deactivateConfirmationMessage:CurrenciesKeys.deactivateMessage);
CrudListConfig<Currency,CurrencyListQuery,CurrenciesListCubit,CurrenciesListEffect> get currenciesListConfig=>CrudListConfig(
 screenId:'finance.currencies',titleKey:CurrenciesKeys.title,manageAccess:Permissions.finance.manage,searchHintKey:CurrenciesKeys.search,addLabelKey:CurrenciesKeys.add,createCubit:()=>sl<CurrenciesListCubit>(),rowId:(c)=>c.id,itemLabel:(c)=>c.name,
 sort:CrudSortConfig<CurrencyListQuery,CurrenciesListCubit>(
  options:const [FilterBarSortOption(key:'code',label:CurrenciesKeys.sortCode),FilterBarSortOption(key:'name',label:CurrenciesKeys.sortName),FilterBarSortOption(key:'createdAt',label:CurrenciesKeys.sortCreated)],
  current:(q)=>[FilterBarSort(q.sortField.name,q.sortAscending)],tableKey:(q)=>q.sortField.name,tableAscending:(q)=>q.sortAscending,
  apply:(c,s)=>_applySorts(c,s),applyTable:(c,s)=>c.setSort(_field(s.key),s.ascending),
 ),
 filterControls:(slot)=>[
  SearchableDropdown<CurrencyStatusFilter>(options:const [CurrencyStatusFilter.active,CurrencyStatusFilter.inactive],labelKey:CurrenciesKeys.status,optionLabel:(v)=>(v==CurrencyStatusFilter.active?CurrenciesKeys.active:CurrenciesKeys.inactive).tr(context:slot.context),value:slot.state.query.status==CurrencyStatusFilter.all?null:slot.state.query.status,allOptionLabel:CurrenciesKeys.allStatuses,mode:SearchableDropdownMode.panel,onChanged:(v)=>slot.cubit.setStatus(v??CurrencyStatusFilter.all)),
  BlocBuilder<CountryPickerCubit,CountryPickerState>(builder:(context,state)=>CoreEntityPickerField<int>(label:CurrenciesKeys.filterCountry.tr(context:context),options:[for(final c in state.options)AppEntityOption(value:c.id,label:c.name,code:c.code)],selected:slot.state.query.countryId==null?const []:[slot.state.query.countryId!],onChanged:(ids)=>slot.cubit.setCountryId(ids.isEmpty?null:ids.first),onQueryChanged:(q,_,__,___)=>context.read<CountryPickerCubit>().search(q),isLoading:state.loading,loadError:state.error==null?null:CurrenciesKeys.countryLoadError.tr(context:context),onRetry:()=>context.read<CountryPickerCubit>().search(''))),
 ],
 activeFilters:(slot)=>[
  if(slot.state.query.search.isNotEmpty)FilterBarFilter(id:FilterBar.searchFilterId,label:CurrenciesKeys.search,value:slot.state.query.search,onRemove:()=>slot.cubit.searchChanged('')),
  if(slot.state.query.status!=CurrencyStatusFilter.all)FilterBarFilter(id:'status',label:CurrenciesKeys.status,value:(slot.state.query.status==CurrencyStatusFilter.active?CurrenciesKeys.active:CurrenciesKeys.inactive).tr(context:slot.context),onRemove:()=>slot.cubit.setStatus(CurrencyStatusFilter.all)),
  if(slot.state.query.countryId!=null)FilterBarFilter(id:'country',label:CurrenciesKeys.filterCountry,value:_countryLabel(slot),onRemove:()=>slot.cubit.setCountryId(null)),
 ],
 breadcrumb:(context)=>AppBreadcrumb(items:[AppBreadcrumbItem(label:FinanceKeys.title,onTap:()=>context.go('/finance/currencies')),const AppBreadcrumbItem(label:CurrenciesKeys.title)]),
 capabilities:const CrudCapabilities(duplicate:false,bulkSelection:false),viewModes:const [AppViewMode.table,AppViewMode.cards],
 flows:CrudFlowsConfig<Currency,CurrenciesListCubit>(showEditor:(context,{item,duplicate=false})=>showCurrencyEditor(context,currency:item),onSaved:(c,{required isNew})=>c.onSaved(isNew:isNew),itemLabel:(c)=>c.name,labels:_labels,activate:(c,item)=>c.activate(item),deactivate:(c,item)=>c.deactivate(item),isActive:(c)=>c.isActive),
 dataSection:(data)=>CrudDataSection<Currency,CurrencyListQuery,CurrenciesListCubit>(
  data:data,labels:_labels,icon:AppIcons.cash,emptyTitleKey:CurrenciesKeys.empty,emptyDescriptionKey:CurrenciesKeys.emptyDescription,noResultsTitleKey:CurrenciesKeys.noResults,noResultsDescriptionKey:CurrenciesKeys.noResultsDescription,
  columns:[
   DataTableColumn(labelKey:CurrenciesKeys.code,sortKey:'code',priority:DataTableColumnPriority.primary,cellBuilder:(ctx,c)=>AppText.raw(c.code)),
   DataTableColumn(labelKey:CurrenciesKeys.name,sortKey:'name',priority:DataTableColumnPriority.primary,cellBuilder:(ctx,c)=>AppText.raw(c.name)),
   DataTableColumn(labelKey:CurrenciesKeys.symbol,cellBuilder:(ctx,c)=>c.symbol==null?const AppText(CommonKeys.noValue):AppText.raw(c.symbol!)),
   DataTableColumn(labelKey:CurrenciesKeys.country,cellBuilder:(ctx,c)=>c.countryName==null?const AppText(CommonKeys.noValue):AppText.raw(c.countryName!)),
   DataTableColumn(labelKey:CurrenciesKeys.decimalPlaces,cellBuilder:(ctx,c)=>AppText.raw(c.decimalPlaces.toString())),
   DataTableColumn(labelKey:CurrenciesKeys.base,cellBuilder:(ctx,c)=>c.isBase?const AppBadge(label:CurrenciesKeys.base,tone:AppBadgeTone.info):const SizedBox.shrink()),
  ],
  statusColumn:CrudStatusColumnConfig<Currency>(labelKey:CurrenciesKeys.status,isActive:(c)=>c.isActive,badgeBuilder:(ctx,c)=>AppBadge(label:c.isActive?CurrenciesKeys.active:CurrenciesKeys.inactive,tone:c.isActive?AppBadgeTone.success:AppBadgeTone.neutral)),
  cardBuilder:(ctx,c)=>Padding(padding:EdgeInsets.all(AppSpacing.md.of(ctx)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[AppText.raw(c.code),AppText.raw(c.name),c.countryName==null?const AppText(CommonKeys.noValue):AppText.raw(c.countryName!),AppBadge(label:c.isBase?CurrenciesKeys.base:(c.isActive?CurrenciesKeys.active:CurrenciesKeys.inactive))])),
 ),
);
void _applySorts(CurrenciesListCubit c,List<FilterBarSort> sorts){if(sorts.isEmpty)return;c.setSort(_field(sorts.first.key),sorts.first.ascending);}
CurrencySortField _field(String key)=>switch(key){'name'=>CurrencySortField.name,'createdAt'=>CurrencySortField.createdAt,_=>CurrencySortField.code};

String _countryLabel(CrudSlotContext<Currency,CurrencyListQuery,CurrenciesListCubit> slot){final id=slot.state.query.countryId!;for(final c in slot.context.read<CountryPickerCubit>().state.options){if(c.id==id)return c.name;}return id.toString();}
