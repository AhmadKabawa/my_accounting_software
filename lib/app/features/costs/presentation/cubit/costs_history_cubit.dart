import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_formatter.dart';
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
  ) async {
    final search = query.search.trim();
    final productId = int.tryParse(search);
    if (search.isNotEmpty && (productId == null || productId <= 0)) {
      return const Left(
        ValidationFailure(messageKey: CostsKeys.invalidProductId),
      );
    }
    final result = await _repository.getHistory(
      page: query.page,
      pageSize: query.pageSize,
      productId: productId,
      from: _startOfBusinessDay(query.from),
      to: _startOfBusinessDay(query.to),
    );
    return result.leftMap(
      (failure) => failure is NotFoundFailure
          ? const NotFoundFailure(messageKey: CostsKeys.historyUnavailable)
          : failure,
    );
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(CostAdjustment item) =>
      Future.value(const Left(UnexpectedFailure()));

  @override
  AppKey get deletedMessageKey => CostsKeys.historyTitle;

  @override
  CostsListEffect buildMutationEffect(PagedMutationKind kind) =>
      CostsListEffect(kind);

  Future<void> setPageSize(int size) => applyQueryAndLoad(
    state.query.copyWith(
      page: AppConfig.defaultPage,
      pageSize: AppConfig.resolvePageSize(size),
    ),
  );

  Future<void> setDateRange({DateTime? from, DateTime? to}) {
    if (isClosed || (from != null && to != null && from.isAfter(to))) {
      return Future.value();
    }
    return applyQueryAndLoad(
      state.query.copyWith(
        from: from,
        to: to,
        clearFrom: from == null,
        clearTo: to == null,
        page: 1,
      ),
    );
  }

  Future<List<int?>> periodCounts(
    CostsHistoryQuery query,
    List<(DateTime, DateTime)> periods,
  ) => Future.wait([
    for (final (start, end) in periods) _countWithin(query, start, end),
  ]);

  Future<int?> _countWithin(
    CostsHistoryQuery query,
    DateTime start,
    DateTime end,
  ) async {
    final from = query.from != null && query.from!.isAfter(start)
        ? query.from!
        : start;
    final to = query.to != null && query.to!.isBefore(end) ? query.to! : end;
    if (from.isAfter(to)) return 0;
    final result = await fetch(
      query.copyWith(page: 1, pageSize: 1, from: from, to: to),
    );
    return result.fold(
      (_) => null,
      (page) => page.totalIsExact ? page.totalCount : null,
    );
  }

  DateTime? _startOfBusinessDay(DateTime? date) => date == null
      ? null
      : DateTime.utc(
          date.year,
          date.month,
          date.day,
        ).subtract(AppDateFormatter.syriaOffset);
}
