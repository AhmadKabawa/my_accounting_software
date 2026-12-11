import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/failures/currency_failures.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
class CurrenciesListEffect { const CurrenciesListEffect(this.kind);final PagedMutationKind kind; }
class CurrenciesListCubit extends PagedListCubit<Currency,CurrencyListQuery,CurrenciesListEffect> {
 CurrenciesListCubit({required CurrenciesRepository repository,required FlashMessages flashMessages}):_repo=repository,super(initialQuery:const CurrencyListQuery(page:AppConfig.defaultPage,pageSize:AppConfig.defaultPageSize),flashMessages:flashMessages);
 final CurrenciesRepository _repo;
 @override Future<Either<Failure,PagedResult<Currency>>> fetch(CurrencyListQuery q)=>_repo.getCurrencies(q);
 @override Future<Either<Failure,Unit>> deleteItem(Currency item)=>Future.value(const Left(CurrencyDeleteForbiddenFailure()));
 @override AppKey get deletedMessageKey=>CurrenciesKeys.noDelete;
 @override CurrenciesListEffect buildMutationEffect(PagedMutationKind k)=>CurrenciesListEffect(k);
 Future<void> setStatus(CurrencyStatusFilter v)=>applyQueryAndLoad(state.query.copyWith(status:v,page:1));
 Future<void> setCountryId(int? id)=>applyQueryAndLoad(state.query.copyWith(countryId:id,clearCountry:id==null,page:1));
 Future<void> setSort(CurrencySortField f,bool a)=>applyQueryAndLoad(state.query.withSort(f,a));
 Future<Either<Failure,Unit>> activate(Currency c)=>runMutation(()=>_repo.setActive(c,true),kind:PagedMutationKind.statusChanged,successMessage:CurrenciesKeys.statusUpdated,flashFailure:true,rowId:c.id);
 Future<Either<Failure,Unit>> deactivate(Currency c)=>runMutation(()=>_repo.setActive(c,false),kind:PagedMutationKind.statusChanged,successMessage:CurrenciesKeys.statusUpdated,flashFailure:true,rowId:c.id);
 Future<void> onSaved({required bool isNew})=>reloadAfterMutation(isNew?PagedMutationKind.created:PagedMutationKind.updated);
}