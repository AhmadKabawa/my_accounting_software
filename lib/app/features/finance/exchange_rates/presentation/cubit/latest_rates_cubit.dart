import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/get_latest_approved_exchange_rates_use_case.dart';

class LatestRatesState extends Equatable {
  const LatestRatesState({
    this.items = const [],
    this.loading = false,
    this.failure,
  });
  final List<ExchangeRate> items;
  final bool loading;
  final Failure? failure;
  @override
  List<Object?> get props => [items, loading, failure];
}

class LatestRatesCubit extends Cubit<LatestRatesState> {
  LatestRatesCubit(this._getLatest) : super(const LatestRatesState());
  final GetLatestApprovedExchangeRatesUseCase _getLatest;
  Future<void> load() async {
    emit(LatestRatesState(items: state.items, loading: true));
    final r = await _getLatest();
    if (isClosed) return;
    r.fold(
      (f) => emit(LatestRatesState(items: state.items, failure: f)),
      (items) => emit(LatestRatesState(items: items)),
    );
  }
}
