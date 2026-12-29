import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currency_country_lookup.dart';

class CountryPickerState extends Equatable {
  const CountryPickerState({
    this.options = const [],
    this.loading = false,
    this.error,
  });
  final List<CountryOption> options;
  final bool loading;
  final String? error;
  CountryPickerState copyWith({
    List<CountryOption>? options,
    bool? loading,
    String? error,
    bool clearError = false,
  }) => CountryPickerState(
    options: options ?? this.options,
    loading: loading ?? this.loading,
    error: clearError ? null : error ?? this.error,
  );
  @override
  List<Object?> get props => [options, loading, error];
}

class CountryPickerCubit extends Cubit<CountryPickerState> {
  CountryPickerCubit(this._lookup) : super(const CountryPickerState());
  final CurrencyCountryLookup _lookup;
  int _version = 0;

  Future<void> search(String query) async {
    if (isClosed) return;
    final version = ++_version;
    emit(state.copyWith(loading: true, clearError: true));
    final result = await _lookup.search(query);
    if (isClosed || version != _version) return;
    result.fold(
      (failure) => emit(
        state.copyWith(loading: false, error: failure.messageKey.key),
      ),
      (items) => emit(
        state.copyWith(options: items, loading: false, clearError: true),
      ),
    );
  }

  Future<CountryOption?> loadById(int id) async {
    if (isClosed) return null;
    final result = await _lookup.byId(id);
    if (isClosed) return null;
    return result.fold((_) => null, (item) {
      if (item == null) return null;
      emit(
        state.copyWith(
          options: [item, ...state.options.where((e) => e.id != id)],
        ),
      );
      return item;
    });
  }
}
