import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';
import 'package:accounting_software/app/features/finance/shared/currency_option.dart';

class CurrencyOptionsState extends Equatable {
  const CurrencyOptionsState({
    this.options = const [],
    this.loading = false,
    this.canRead = false,
    this.error,
  });

  final List<CurrencyOption> options;
  final bool loading;
  final bool canRead;
  final String? error;

  CurrencyOptionsState copyWith({
    List<CurrencyOption>? options,
    bool? loading,
    bool? canRead,
    String? error,
    bool clearError = false,
  }) => CurrencyOptionsState(
    options: options ?? this.options,
    loading: loading ?? this.loading,
    canRead: canRead ?? this.canRead,
    error: clearError ? null : error ?? this.error,
  );

  CurrencyOption? byId(int? id) {
    if (id == null) return null;
    for (final currency in options) {
      if (currency.id == id) return currency;
    }
    return null;
  }

  @override
  List<Object?> get props => [options, loading, canRead, error];
}

class CurrencyOptionsCubit extends Cubit<CurrencyOptionsState> {
  CurrencyOptionsCubit(this._getCurrencies, this._access)
    : super(const CurrencyOptionsState());

  final GetCurrenciesUseCase _getCurrencies;
  final AccessCubit _access;

  bool get _canRead => _access.state.isReady && _access.canAny([
    Permissions.finance.view,
    Permissions.finance.manage,
    Permissions.finance.payments,
    Permissions.accounting.view,
    Permissions.pos.session,
    Permissions.pos.manage,
    Permissions.reconcile.cash,
    Permissions.sales.post,
    Permissions.masterData.manage,
  ]);

  Future<void> load() async {
    if (!_canRead) {
      emit(state.copyWith(
        loading: false,
        canRead: false,
        error: ErrorKeys.permission.key,
      ));
      return;
    }

    emit(state.copyWith(
      loading: true,
      canRead: true,
      clearError: true,
    ));
    final result = await _getCurrencies(
      const CurrencyListQuery(
        status: CurrencyStatusFilter.all,
        pageSize: 1000,
      ),
    );
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(
        loading: false,
        error: failure.messageKey.key,
      )),
      (page) => emit(state.copyWith(
        options: page.items.map(CurrencyOption.fromCurrency).toList(),
        loading: false,
        clearError: true,
      )),
    );
  }
}
