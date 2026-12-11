import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_draft.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rate_form_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
class ExchangeRateEditorDialog extends StatefulWidget {
 const ExchangeRateEditorDialog({super.key,this.seed});final ExchangeRate? seed;
 @override State<ExchangeRateEditorDialog> createState()=>_ExchangeRateEditorDialogState();
}
class _ExchangeRateEditorDialogState extends State<ExchangeRateEditorDialog>{
 late final CrudEditorFields _fields;int? _from,_to;DateTime? _date;ExchangeRateSource _source=ExchangeRateSource.manual;bool _approved=false;
 int? _initialFrom,_initialTo;DateTime? _initialDate;late ExchangeRateSource _initialSource;late bool _initialApproved;
 TextEditingController get _rate=>_fields['rate'];TextEditingController get _note=>_fields['note'];
 bool get _extraDirty=>_from!=_initialFrom||_to!=_initialTo||_date!=_initialDate||_source!=_initialSource||_approved!=_initialApproved;
 bool get _canManage=>context.read<AccessCubit>().can(Permissions.fxRates.manage);
 bool get _canManual=>context.read<AccessCubit>().can(Permissions.fxRates.manual);
 @override void initState(){super.initState();final s=widget.seed;_from=s?.fromCurrencyId;_to=s?.toCurrencyId;_date=DateTime.now();final canManual=context.read<AccessCubit>().can(Permissions.fxRates.manual);_source=s==null?(canManual?ExchangeRateSource.manual:ExchangeRateSource.system):ExchangeRateSource.fromCode(s.source);_approved=false;
  _initialFrom=_from;_initialTo=_to;_initialDate=_date;_initialSource=_source;_initialApproved=_approved;
  _fields=CrudEditorFields(initialValues:{'rate':s?.rate??'','note':s?.note??''});
 }
 @override void dispose(){_fields.dispose();super.dispose();}
 void _changed(CrudEditorScope s){s..clearFailure()..changed();}
 List<AppEntityOption<ExchangeRateSource>> _sources(BuildContext context)=>[
  if(_canManual)AppEntityOption(value:ExchangeRateSource.manual,label:ExchangeRatesKeys.manual.tr(context:context)),
  if(_canManage)...[
   AppEntityOption(value:ExchangeRateSource.system,label:ExchangeRatesKeys.system.tr(context:context)),
   AppEntityOption(value:ExchangeRateSource.bank,label:ExchangeRatesKeys.bank.tr(context:context)),
   AppEntityOption(value:ExchangeRateSource.market,label:ExchangeRatesKeys.market.tr(context:context)),
  ],
 ];
 String? _rateError(String? value){
  final raw=(value??'').trim();if(raw.isEmpty)return ExchangeRatesKeys.required.tr(context:context);
  try{final d=Decimal.parse(raw);final parts=raw.replaceFirst('-','').split('.');if(d<=Decimal.zero)return ExchangeRatesKeys.positiveRate.tr(context:context);if(parts.length>1&&parts.last.length>8)return ExchangeRatesKeys.ratePrecision.tr(context:context);if(parts.first.length>12)return ExchangeRatesKeys.rateTooLarge.tr(context:context);return null;}catch(_){return ExchangeRatesKeys.positiveRate.tr(context:context);}
 }
 String? _noteError(String? value)=>_source==ExchangeRateSource.manual&&(value?.trim().isEmpty??true)?ExchangeRatesKeys.manualNoteRequired.tr(context:context):null;
 Future<void> _save() async {
  final options=context.read<CurrencyOptionsCubit>().state;
  final from=options.byId(_from),to=options.byId(_to);
  if(_from==null||_to==null||_date==null||from==null||to==null)return;
  final rate=Decimal.parse(_rate.text.trim());
  final canCreate=_source==ExchangeRateSource.manual?_canManual:_canManage;
  if(!canCreate||(_approved&&!_canManage)||!from.isActive||!to.isActive||_from==_to)return;
  final date=DateTime.utc(_date!.year,_date!.month,_date!.day).toIso8601String();
  await context.read<ExchangeRateFormCubit>().save(ExchangeRateDraft(fromCurrencyId:_from!,toCurrencyId:_to!,rate:rate.toString(),rateDate:date,source:_source.code,note:_note.text.trim().isEmpty?null:_note.text.trim(),isApproved:_approved));
 }
 void _resetFeature(){setState((){_from=_initialFrom;_to=_initialTo;_date=_initialDate;_source=_initialSource;_approved=_initialApproved;});}
 VoidCallback? _clearFeature(){
  final oldFrom=_from,oldTo=_to,oldDate=_date,oldSource=_source,oldApproved=_approved;
  setState((){_from=null;_to=null;_date=null;_source=_canManual?ExchangeRateSource.manual:ExchangeRateSource.system;_approved=false;});
  return ()=>setState((){_from=oldFrom;_to=oldTo;_date=oldDate;_source=oldSource;_approved=oldApproved;});
 }
 @override Widget build(BuildContext context)=>BlocBuilder<CurrencyOptionsCubit,CurrencyOptionsState>(builder:(context,options)=>CrudEditorDialog<ExchangeRateFormCubit,ExchangeRateFormStatus,ExchangeRateFormEffect>(
  cubit:context.read<ExchangeRateFormCubit>(),fields:_fields,mode:CrudEditorMode.add,
  labels:const CrudEditorLabels(addTitle:ExchangeRatesKeys.addTitle,editTitle:ExchangeRatesKeys.addTitle,duplicateTitle:ExchangeRatesKeys.addTitle,subtitle:ExchangeRatesKeys.title,save:ExchangeRatesKeys.add,cancel:CommonKeys.cancel),
  isSaving:(s)=>s==ExchangeRateFormStatus.saving,
  outcome:(e)=>switch(e){ExchangeRateSavedEffect()=>const CrudEditorSuccess(),ExchangeRateSaveFailedEffect(:final messageKey,:final fieldErrors)=>CrudEditorFailure(messageKey,fieldErrors:fieldErrors)},
  onSave:_save,extraDirty:_extraDirty,onReset:_resetFeature,onClearAll:_clearFeature,
  builder:(context,scope){
   final currencies=[for(final c in options.options.where((c)=>c.isActive))AppEntityOption(value:c.id,label:'${c.code} — ${c.name}',code:c.code)];
   return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    if(options.loading)const LinearProgressIndicator(),
    if(options.error!=null)AppText(ExchangeRatesKeys.invalidCurrency),
    AppEntityPicker<int>(label:ExchangeRatesKeys.from.tr(context:context),options:currencies,selected:_from==null?const []:[_from!],isLoading:options.loading,errorText:scope.fieldErrorFor('from_currency_id')?.tr(context:context),onChanged:(v){setState(()=>_from=v.isEmpty?null:v.first);_changed(scope);}),
    AppEntityPicker<int>(label:ExchangeRatesKeys.to.tr(context:context),options:currencies,selected:_to==null?const []:[_to!],isLoading:options.loading,errorText:scope.fieldErrorFor('to_currency_id')?.tr(context:context),onChanged:(v){setState(()=>_to=v.isEmpty?null:v.first);_changed(scope);}),
    if(_from!=null&&_from==_to)AppText(ExchangeRatesKeys.differentCurrencies,color:Theme.of(context).colorScheme.error),
    if((_from!=null&&options.byId(_from)?.isActive==false)||(_to!=null&&options.byId(_to)?.isActive==false))AppText(ExchangeRatesKeys.activeCurrencies,color:Theme.of(context).colorScheme.error),
    AppTextField(controller:_rate,labelKey:ExchangeRatesKeys.rate,keyboardType:const TextInputType.numberWithOptions(decimal:true),textDirection:TextDirection.ltr,validator:(v)=>scope.fieldErrorFor('rate')?.tr(context:context)??_rateError(v),onChanged:(_)=>_changed(scope)),
    AppDatePickerField(label:ExchangeRatesKeys.date,value:_date,onChanged:(v){setState(()=>_date=v);_changed(scope);},errorText:scope.fieldErrorFor('rate_date')?.tr(context:context),validator:(v)=>v==null?ExchangeRatesKeys.dateInvalid.tr(context:context):null),
    AppEntityPicker<ExchangeRateSource>(label:ExchangeRatesKeys.source.tr(context:context),options:_sources(context),selected:[_source],onChanged:(v){if(v.isNotEmpty){setState(()=>_source=v.first);_changed(scope);}}),
    AppTextField(controller:_note,labelKey:ExchangeRatesKeys.note,maxLines:2,validator:_noteError,onChanged:(_)=>_changed(scope)),
    AppSwitch(value:_approved,labelKey:_approved?ExchangeRatesKeys.approved:ExchangeRatesKeys.pending,onChanged:_canManage?(v){setState(()=>_approved=v);_changed(scope);}:null),
   ]);
  },
 ));
}
