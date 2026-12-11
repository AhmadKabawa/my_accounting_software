import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/shared/currency_option.dart';
class CurrencyOptionsState extends Equatable {
 const CurrencyOptionsState({this.options=const [],this.loading=false,this.error});
 final List<CurrencyOption> options;final bool loading;final String? error;
 CurrencyOptionsState copyWith({List<CurrencyOption>? options,bool? loading,String? error,bool clearError=false})=>CurrencyOptionsState(options:options??this.options,loading:loading??this.loading,error:clearError?null:error??this.error);
 CurrencyOption? byId(int? id){if(id==null)return null;for(final c in options){if(c.id==id)return c;}return null;}
 @override List<Object?> get props=>[options,loading,error];
}
class CurrencyOptionsCubit extends Cubit<CurrencyOptionsState> {
 CurrencyOptionsCubit(this._api):super(const CurrencyOptionsState());
 final IApiClient _api;static const _endpoint=AppEndpoint('/rest/v1/currencies');
 Future<void> load() async {
  emit(state.copyWith(loading:true,clearError:true));
  final result=await _api.get<List<CurrencyOption>>(_endpoint,queryParameters:{'select':'id,code,name,symbol,is_active,decimal_places,rounding_increment:rounding_increment::text,rounding_method','order':'code.asc,id.asc','limit':'1000'},fromJsonList:(rows)=>rows.map((raw){
   final r=raw as Map<String,dynamic>;
   return CurrencyOption(id:int.parse(r['id'].toString()),code:r['code'] as String,name:r['name'] as String,symbol:r['symbol'] as String?,isActive:r['is_active'] as bool? ?? true,decimalPlaces:int.tryParse(r['decimal_places'].toString())??2,roundingIncrement:r['rounding_increment'].toString(),roundingMethod:r['rounding_method'] as String? ?? 'HALF_UP');
  }).toList());
  if(isClosed)return;
  result.when(success:(items)=>emit(state.copyWith(options:items,loading:false,clearError:true)),failure:(e)=>emit(state.copyWith(loading:false,error:ExceptionMapper.map(e).messageKey.key)));
 }
}