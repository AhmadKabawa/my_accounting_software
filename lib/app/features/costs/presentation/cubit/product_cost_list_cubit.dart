import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import '../../domain/costs_query.dart';
import '../../domain/product_cost_list_repository.dart';
import '../localization/costs_keys.dart';
import 'costs_list_effect.dart';

class ProductCostListCubit
    extends PagedListCubit<ProductCostRow, CostsQuery, CostsListEffect> {
  ProductCostListCubit(this.repository, {required super.flashMessages})
    : super(initialQuery: const CostsQuery());

  final ProductCostListRepository repository;

  @override
  Future<Either<Failure, PagedResult<ProductCostRow>>> fetch(
    CostsQuery query,
  ) async {
    final result = await repository.page(query);
    return result.fold(
      (failure) => Left(
        failure is NotFoundFailure
            ? const NotFoundFailure(
                messageKey: CostsKeys.productSummaryUnavailable,
              )
            : failure,
      ),
      (page) => Right(
        PagedResult(
          items: page.items,
          totalCount: page.totalCount,
          currentPage: page.currentPage,
          totalPages: page.totalPages,
        ),
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(ProductCostRow item) async =>
      const Left(PermissionFailure());

  @override
  AppKey get deletedMessageKey => CostsKeys.title;

  @override
  CostsListEffect buildMutationEffect(PagedMutationKind kind) =>
      CostsListEffect(kind);

  Future<List<int?>> productCounts(CostsQuery query, int? base) => Future.wait([
    fetch(
      query.copyWith(page: 1, pageSize: 1, clearCurrency: true),
    ).then((result) => result.fold((_) => null, (page) => page.totalCount)),
    if (base == null)
      Future<int?>.value()
    else
      fetch(
        query.copyWith(page: 1, pageSize: 1, currencyId: base),
      ).then((result) => result.fold((_) => null, (page) => page.totalCount)),
  ]);

  Future<void> setCurrency(int? value) => applyQueryAndLoad(
    state.query.copyWith(
      page: 1,
      currencyId: value,
      clearCurrency: value == null,
    ),
  );

  Future<void> setSort(String? key, bool ascending) => applyQueryAndLoad(
    state.query.copyWith(
      page: 1,
      sort: key == 'product_name' ? key : 'updated_at',
      ascending: ascending,
    ),
  );
}
