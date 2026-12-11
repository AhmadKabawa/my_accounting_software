import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currency_form_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/widgets/currency_country_picker_field.dart';
class CurrencyEditorDialog extends StatefulWidget {
 const CurrencyEditorDialog({super.key,this.currency});final Currency? currency;
 @override State<CurrencyEditorDialog> createState()=>_CurrencyEditorDialogState();
}
class _CurrencyEditorDialogState extends State<CurrencyEditorDialog>{
 late final CrudEditorFields _fields;int? _countryId,_initialCountry;late bool _active,_initialActive;late MoneyRoundingMethod _method,_initialMethod;
 TextEditingController get _code=>_fields['code'];TextEditingController get _name=>_fields['name'];TextEditingController get _symbol=>_fields['symbol'];TextEditingController get _places=>_fields['decimal_places'];TextEditingController get _increment=>_fields['rounding_increment'];
 bool get _extraDirty=>_countryId!=_initialCountry||_active!=_initialActive||_method!=_initialMethod;
 @override void initState(){super.initState();final c=widget.currency;_countryId=c?.countryId;_initialCountry=_countryId;_active=c?.isActive??true;_initialActive=_active;_method=MoneyRoundingMethod.fromCode(c?.roundingMethod??'HALF_UP');_initialMethod=_method;
  _fields=CrudEditorFields(initialValues:{'code':c?.code??'','name':c?.name??'','symbol':c?.symbol??'','decimal_places':'${c?.decimalPlaces??2}','rounding_increment':c?.roundingIncrement.toString()??'0'});
  if(_countryId!=null)WidgetsBinding.instance.addPostFrameCallback((_)=>context.read<CountryPickerCubit>().loadById(_countryId!));
 }
 @override void dispose(){_fields.dispose();super.dispose();}
 void _changed(CrudEditorScope s){s..clearFailure()..changed();}
 String? _placesError(String? v){final n=int.tryParse(v??'');return n==null||n<0||n>8?CurrenciesKeys.decimalPlacesRange.tr(context:context):null;}
 String? _incrementError(String? v){final s=(v??'').trim();try{final d=Decimal.parse(s);final p=s.split('.');if(d.isNegative||(p.length>1&&p.last.length>6))return CurrenciesKeys.incrementInvalid.tr(context:context);return null;}catch(_){return CurrenciesKeys.incrementInvalid.tr(context:context);}}
 Future<void> _save()=>context.read<CurrencyFormCubit>().save(id:widget.currency?.id,draft:CurrencyDraft(code:_code.text.trim().toUpperCase(),name:_name.text.trim(),symbol:_symbol.text.trim().isEmpty?null:_symbol.text.trim(),countryId:_countryId,decimalPlaces:int.parse(_places.text),roundingIncrement:Decimal.parse(_increment.text).toString(),roundingMethod:_method.code,isActive:_active));
 @override Widget build(BuildContext context)=>CrudEditorDialog<CurrencyFormCubit,CurrencyFormStatus,CurrencyFormEffect>(
  cubit:context.read<CurrencyFormCubit>(),fields:_fields,mode:widget.currency==null?CrudEditorMode.add:CrudEditorMode.edit,
  labels:const CrudEditorLabels(addTitle:CurrenciesKeys.addTitle,editTitle:CurrenciesKeys.edit,duplicateTitle:CurrenciesKeys.addTitle,subtitle:CurrenciesKeys.title,save:CurrenciesKeys.save,cancel:CurrenciesKeys.cancel),
  isSaving:(s)=>s==CurrencyFormStatus.saving,outcome:(e)=>switch(e){CurrencySavedEffect()=>const CrudEditorSuccess(),CurrencySaveFailedEffect(:final messageKey,:final fieldErrors)=>CrudEditorFailure(messageKey,fieldErrors:fieldErrors)},
  onSave:_save,extraDirty:_extraDirty,onReset:(){setState((){_countryId=_initialCountry;_active=_initialActive;_method=_initialMethod;});if(_initialCountry!=null)context.read<CountryPickerCubit>().loadById(_initialCountry!);},onClearAll:(){setState((){_countryId=null;_active=true;_method=MoneyRoundingMethod.halfUp;});return null;},
  builder:(context,scope)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   AppTextField(controller:_code,labelKey:CurrenciesKeys.code,readOnly:widget.currency!=null,textDirection:TextDirection.ltr,textCapitalization:TextCapitalization.characters,inputFormatters:[LengthLimitingTextInputFormatter(10),TextInputFormatter.withFunction((a,b)=>b.copyWith(text:b.text.toUpperCase(),selection:b.selection))],validator:(v){final s=v?.trim()??'';if(s.isEmpty)return CurrenciesKeys.required.tr(context:context);if(s.length>10)return CurrenciesKeys.codeTooLong.tr(context:context);return scope.fieldErrorFor('code')?.tr(context:context);},onChanged:(_)=>_changed(scope)),
   AppTextField(controller:_name,labelKey:CurrenciesKeys.name,validator:(v){final s=v?.trim()??'';if(s.isEmpty)return CurrenciesKeys.required.tr(context:context);if(s.length>100)return CurrenciesKeys.nameTooLong.tr(context:context);return null;},onChanged:(_)=>_changed(scope)),
   AppTextField(controller:_symbol,labelKey:CurrenciesKeys.symbol,validator:(v)=>(v?.length??0)>10?CurrenciesKeys.symbolTooLong.tr(context:context):null,onChanged:(_)=>_changed(scope)),
   CurrencyCountryPickerField(value:_countryId,errorText:scope.fieldErrorFor('country_id')?.tr(context:context),onChanged:(v)=>setState(()=>_countryId=v),onDirty:()=>_changed(scope)),
   AppTextField(controller:_places,labelKey:CurrenciesKeys.decimalPlaces,keyboardType:TextInputType.number,inputFormatters:[FilteringTextInputFormatter.digitsOnly,LengthLimitingTextInputFormatter(1)],validator:_placesError,onChanged:(_)=>_changed(scope)),
   AppTextField(controller:_increment,labelKey:CurrenciesKeys.roundingIncrement,keyboardType:const TextInputType.numberWithOptions(decimal:true),textDirection:TextDirection.ltr,validator:_incrementError,onChanged:(_)=>_changed(scope)),
   AppText(CurrenciesKeys.roundingIncrementHelp),
   AppEntityPicker<MoneyRoundingMethod>(label:CurrenciesKeys.roundingMethod.tr(context:context),options:[AppEntityOption(value:MoneyRoundingMethod.halfUp,label:CurrenciesKeys.halfUp.tr(context:context)),AppEntityOption(value:MoneyRoundingMethod.up,label:CurrenciesKeys.up.tr(context:context)),AppEntityOption(value:MoneyRoundingMethod.down,label:CurrenciesKeys.down.tr(context:context))],selected:[_method],onChanged:(v){setState(()=>_method=v.first);_changed(scope);}),
   if(widget.currency?.isBase==true)AppText(CurrenciesKeys.base),
   AppSwitch(value:_active,labelKey:_active?CurrenciesKeys.active:CurrenciesKeys.inactive,onChanged:widget.currency?.isBase==true?null:(v){setState(()=>_active=v);_changed(scope);}),
   _preview(),
  ]),
 );
 Widget _preview(){try{final p=int.parse(_places.text);final i=Decimal.parse(_increment.text);final r=MoneyRounding(decimalPlaces:p,roundingIncrement:i,method:_method);final rounded=Money.parse('123.456789',widget.currency?.id??0).rounded(r).toPlainString();return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[AppText(CurrenciesKeys.preview),AppText.raw('${CurrenciesKeys.previewAmount.tr(context:context)} → $rounded ${widget.currency?.symbol??_code.text.toUpperCase()}')]);}catch(_){return AppText(CurrenciesKeys.roundingPreviewUnavailable);}}
}