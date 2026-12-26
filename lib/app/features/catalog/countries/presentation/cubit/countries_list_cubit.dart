import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/types/bulk_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_list_query.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/repositories/countries_repository.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/countries_list_effect.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';

class CountriesListCubit
    extends PagedListCubit<Country, CountryListQuery, CountriesMutatedEffect> {
  CountriesListCubit({
    required CountriesRepository repository,
    required super.flashMessages,
  }) : _repository = repository,
       super(
         initialQuery: const CountryListQuery(
           page: AppConfig.defaultPage,
           pageSize: AppConfig.defaultPageSize,
         ),
       );

  final CountriesRepository _repository;

  @override
  Future<Either<Failure, PagedResult<Country>>> fetch(CountryListQuery query) =>
      _repository.getCountries(query);

  @override
  Future<Either<Failure, Unit>> deleteItem(Country item) =>
      _repository.deleteCountry(item.id);

  @override
  AppKey get deletedMessageKey => CountriesKeys.deleted;

  @override
  CountriesMutatedEffect buildMutationEffect(PagedMutationKind kind) =>
      CountriesMutatedEffect.fromPaged(kind);

  Future<List<int?>> countByStatus(CountryListQuery query) => Future.wait([
    for (final status in [
      CountryStatusFilter.active,
      CountryStatusFilter.inactive,
    ])
      fetch(query.copyWith(status: status, page: 1, pageSize: 1)).then(
        (result) => result.fold(
          (_) => null,
          (page) => page.totalIsExact ? page.totalCount : null,
        ),
      ),
  ]);

  Future<void> setSort(String? key, bool ascending) => applyQueryAndLoad(
    state.query.copyWith(
      page: 1,
      sort: key == 'code' ? CountrySort.code : CountrySort.name,
      ascending: ascending,
    ),
  );

  Future<void> setStatus(CountryStatusFilter value) =>
      applyQueryAndLoad(state.query.copyWith(status: value, page: 1));

  Future<Either<Failure, Unit>> activate(int id) => runMutation(
    () => _repository.setCountryActive(id: id, isActive: true),
    kind: PagedMutationKind.statusChanged,
    successMessage: CountriesKeys.statusUpdated,
    flashFailure: true,
    rowId: id,
  );

  Future<Either<Failure, Unit>> deactivate(int id) => runMutation(
    () => _repository.setCountryActive(id: id, isActive: false),
    kind: PagedMutationKind.statusChanged,
    successMessage: CountriesKeys.statusUpdated,
    flashFailure: true,
    rowId: id,
  );

  Future<BulkResult<Country>> bulkActivate(Iterable<Country> items) => runBulk(
    items: items,
    action: (item) => _repository.setCountryActive(id: item.id, isActive: true),
    kind: PagedMutationKind.statusChanged,
    successMessage: CountriesKeys.statusUpdated,
  );

  Future<BulkResult<Country>> bulkDeactivate(Iterable<Country> items) =>
      runBulk(
        items: items,
        action: (item) =>
            _repository.setCountryActive(id: item.id, isActive: false),
        kind: PagedMutationKind.statusChanged,
        successMessage: CountriesKeys.statusUpdated,
      );

  Future<void> onSaved({required bool isNew}) => reloadAfterMutation(
    isNew ? PagedMutationKind.created : PagedMutationKind.updated,
  );
}
