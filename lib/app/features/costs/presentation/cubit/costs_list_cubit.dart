import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_effect.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';

class CostsListCubit
    extends PagedListCubit<CostEntry, CostsQuery, CostsListEffect> {
  CostsListCubit({
    required CostsRepository repository,
    required super.flashMessages,
  }) : _repository = repository,
       super(
         initialQuery: const CostsQuery(
           page: AppConfig.defaultPage,
           pageSize: AppConfig.defaultPageSize,
         ),
       );

  final CostsRepository _repository;
  bool get searchWasTruncated => _repository.searchWasTruncated;

  @override
  Future<Either<Failure, PagedResult<CostEntry>>> fetch(CostsQuery query) =>
      _repository.getCosts(query);

  // Cost rows are never deleted from this screen.
  @override
  Future<Either<Failure, Unit>> deleteItem(CostEntry item) =>
      Future.value(const Left(UnexpectedFailure()));

  @override
  AppKey get deletedMessageKey => CostsKeys.title;

  @override
  CostsListEffect buildMutationEffect(PagedMutationKind kind) =>
      CostsListEffect(kind);

  Future<void> setPageSize(int size) => applyQueryAndLoad(
    state.query.copyWith(
      page: AppConfig.defaultPage,
      pageSize: AppConfig.resolvePageSize(size),
    ),
  );

  Future<void> setCurrency(int? currencyId) {
    if (isClosed) return Future.value();
    return applyQueryAndLoad(
      state.query.copyWith(
        currencyId: currencyId,
        clearCurrency: currencyId == null,
        page: 1,
      ),
    );
  }

  Future<void> setSort(String field, bool ascending) {
    if (!const {
      'updated_at',
      'average_cost',
      'last_purchase_cost',
    }.contains(field)) {
      return Future.value();
    }
    return applyQueryAndLoad(
      state.query.copyWith(sort: field, ascending: ascending, page: 1),
    );
  }

  Future<void> onCostSaved() => reloadAfterMutation(PagedMutationKind.updated);
}
