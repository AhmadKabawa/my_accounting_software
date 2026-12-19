import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/costs_history_query.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_list_effect.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';

class CostsHistoryCubit
    extends PagedListCubit<CostAdjustment, CostsHistoryQuery, CostsListEffect> {
  CostsHistoryCubit({
    required CostsRepository repository,
    required super.flashMessages,
  }) : _repository = repository,
       super(
         initialQuery: const CostsHistoryQuery(
           page: AppConfig.defaultPage,
           pageSize: AppConfig.defaultPageSize,
         ),
       );

  final CostsRepository _repository;

  @override
  Future<Either<Failure, PagedResult<CostAdjustment>>> fetch(
    CostsHistoryQuery query,
  ) => _repository.getHistory(
    page: query.page,
    pageSize: query.pageSize,
    targetType: query.targetType,
    from: query.from,
    to: query.to,
  );

  @override
  Future<Either<Failure, Unit>> deleteItem(CostAdjustment item) =>
      Future.value(const Left(UnexpectedFailure()));

  @override
  AppKey get deletedMessageKey => CostsKeys.historyTitle;

  @override
  CostsListEffect buildMutationEffect(PagedMutationKind kind) =>
      CostsListEffect(kind);

  Future<void> setTargetType(String? value) => applyQueryAndLoad(
    state.query.copyWith(
      targetType: value,
      clearTargetType: value == null,
      page: 1,
    ),
  );

  Future<void> setDateRange({DateTime? from, DateTime? to}) =>
      applyQueryAndLoad(
        state.query.copyWith(
          from: from,
          to: to,
          clearFrom: from == null,
          clearTo: to == null,
          page: 1,
        ),
      );
}
