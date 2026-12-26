import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list_query.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_list_effect.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PriceListListCubit
    extends PagedListCubit<PriceList, PriceListQuery, PriceListMutatedEffect> {
  PriceListListCubit({
    required PricingRepository repository,
    required super.flashMessages,
  }) : _repository = repository,
       super(
         initialQuery: const PriceListQuery(
           page: AppConfig.defaultPage,
           pageSize: AppConfig.defaultPageSize,
         ),
       );

  final PricingRepository _repository;

  @override
  Future<Either<Failure, PagedResult<PriceList>>> fetch(PriceListQuery query) =>
      _repository.getPriceLists(query);

  @override
  Future<Either<Failure, Unit>> deleteItem(PriceList item) =>
      Future.value(const Left(UnexpectedFailure()));

  @override
  AppKey get deletedMessageKey => PricingKeys.priceLists;

  @override
  PriceListMutatedEffect buildMutationEffect(PagedMutationKind kind) =>
      PriceListMutatedEffect.fromPaged(kind);

  Future<void> setType(PriceListTypeFilter value) =>
      applyQueryAndLoad(state.query.copyWith(type: value, page: 1));
  Future<List<int?>> countByStatus(PriceListQuery query) => Future.wait([
    for (final status in [
      PriceListStatusFilter.active,
      PriceListStatusFilter.inactive,
    ])
      fetch(query.copyWith(status: status, page: 1, pageSize: 1)).then(
        (result) => result.fold(
          (_) => null,
          (page) => page.totalIsExact ? page.totalCount : null,
        ),
      ),
  ]);

  Future<void> setStatus(PriceListStatusFilter value) =>
      applyQueryAndLoad(state.query.copyWith(status: value, page: 1));
  Future<void> setShowMerged(bool value) =>
      applyQueryAndLoad(state.query.copyWith(showMerged: value, page: 1));
  Future<void> setSort(String field, bool ascending) => applyQueryAndLoad(
    state.query.copyWith(sort: field, ascending: ascending, page: 1),
  );

  Future<Either<Failure, Unit>> setActive(PriceList item, bool active) {
    if (item.mergedIntoId != null)
      return Future.value(const Left(UnexpectedFailure()));
    if (!active && item.isDefault) {
      return Future.value(const Left(PricingDefaultCannotDeactivateFailure()));
    }
    return runMutation(
      () => _repository.setPriceListActive(item.id, active),
      kind: PagedMutationKind.statusChanged,
      successMessage: PricingKeys.isActive,
      flashFailure: true,
      rowId: item.id,
    );
  }

  Future<Either<Failure, Unit>> setDefault(PriceList item) {
    if (item.mergedIntoId != null)
      return Future.value(const Left(UnexpectedFailure()));
    return runMutation(
      () => _repository.setDefaultPriceList(item.id),
      kind: PagedMutationKind.updated,
      successMessage: PricingKeys.defaultList,
      flashFailure: true,
      rowId: item.id,
    );
  }

  Future<void> onSaved({required bool isNew}) => reloadAfterMutation(
    isNew ? PagedMutationKind.created : PagedMutationKind.updated,
  );
}

class PricingDefaultCannotDeactivateFailure extends Failure {
  const PricingDefaultCannotDeactivateFailure()
    : super(messageKey: PricingKeys.defaultCannotDeactivate);
}
