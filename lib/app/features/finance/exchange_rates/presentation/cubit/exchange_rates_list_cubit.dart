import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/failures/exchange_rate_failures.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/get_exchange_rates_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/set_exchange_rate_approval_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';

class ExchangeRatesListEffect {
  const ExchangeRatesListEffect(this.kind);
  final PagedMutationKind kind;
}

class ExchangeRatesListCubit
    extends
        PagedListCubit<
          ExchangeRate,
          ExchangeRateListQuery,
          ExchangeRatesListEffect
        > {
  ExchangeRatesListCubit({
    required GetExchangeRatesUseCase getRates,
    required SetExchangeRateApprovalUseCase setApproval,
    required FlashMessages flashMessages,
  }) : _getRates = getRates,
       _setApproval = setApproval,
       super(
         initialQuery: const ExchangeRateListQuery(
           page: AppConfig.defaultPage,
           pageSize: AppConfig.defaultPageSize,
         ),
         flashMessages: flashMessages,
       );
  final GetExchangeRatesUseCase _getRates;
  final SetExchangeRateApprovalUseCase _setApproval;
  @override
  Future<Either<Failure, PagedResult<ExchangeRate>>> fetch(
    ExchangeRateListQuery q,
  ) => _getRates(q);
  @override
  Future<Either<Failure, Unit>> deleteItem(ExchangeRate item) =>
      Future.value(const Left(ExchangeRateImmutableFailure()));
  @override
  AppKey get deletedMessageKey => ExchangeRatesKeys.immutable;
  @override
  ExchangeRatesListEffect buildMutationEffect(PagedMutationKind k) =>
      ExchangeRatesListEffect(k);
  Future<void> setFrom(int? id) => applyQueryAndLoad(
    state.query.copyWith(fromCurrencyId: id, clearFrom: id == null, page: 1),
  );
  Future<void> setTo(int? id) => applyQueryAndLoad(
    state.query.copyWith(toCurrencyId: id, clearTo: id == null, page: 1),
  );
  Future<void> setSource(ExchangeRateSourceFilter v) =>
      applyQueryAndLoad(state.query.copyWith(source: v, page: 1));
  Future<List<int?>> counts(ExchangeRateListQuery query) => Future.wait([
    for (final filter in [
      ExchangeRateApprovalFilter.approved,
      ExchangeRateApprovalFilter.pending,
    ])
      fetch(query.copyWith(approval: filter, page: 1, pageSize: 1)).then(
        (result) => result.fold(
          (_) => null,
          (page) => page.totalIsExact ? page.totalCount : null,
        ),
      ),
  ]);

  Future<void> setApproval(ExchangeRateApprovalFilter v) =>
      applyQueryAndLoad(state.query.copyWith(approval: v, page: 1));
  Future<void> setDateFrom(DateTime? v) => applyQueryAndLoad(
    state.query.copyWith(dateFrom: v, clearDateFrom: v == null, page: 1),
  );
  Future<void> setDateTo(DateTime? v) => applyQueryAndLoad(
    state.query.copyWith(dateTo: v, clearDateTo: v == null, page: 1),
  );
  Future<void> setSort(ExchangeRateSortField f, bool a) =>
      applyQueryAndLoad(state.query.withSort(f, a));
  Future<Either<Failure, Unit>> approve(ExchangeRate r) => runMutation(
    () =>
        _setApproval(SetExchangeRateApprovalParams(id: r.id, isApproved: true)),
    kind: PagedMutationKind.statusChanged,
    successMessage: ExchangeRatesKeys.statusUpdated,
    flashFailure: true,
    rowId: r.id,
  );
  Future<Either<Failure, Unit>> stop(ExchangeRate r) => runMutation(
    () => _setApproval(
      SetExchangeRateApprovalParams(id: r.id, isApproved: false),
    ),
    kind: PagedMutationKind.statusChanged,
    successMessage: ExchangeRatesKeys.statusUpdated,
    flashFailure: true,
    rowId: r.id,
  );
  Future<void> onSaved() => reloadAfterMutation(PagedMutationKind.created);
}
