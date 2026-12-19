import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';

class CountryOption extends Equatable {
  const CountryOption(this.id, this.name, this.code, this.isActive);
  final int id;
  final String name, code;
  final bool isActive;
  @override
  List<Object?> get props => [id, name, code, isActive];
}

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
  CountryPickerCubit(this._api) : super(const CountryPickerState());
  final IApiClient _api;
  int _version = 0;
  static const _endpoint = AppEndpoint('/rest/v1/countries');
  Future<void> search(String query) async {
    final version = ++_version;
    emit(state.copyWith(loading: true, clearError: true));
    final term = PostgrestValue.escapeLike(query.trim());
    final result = await _api.get<List<CountryOption>>(
      _endpoint,
      queryParameters: {
        'select': 'id,name,code,is_active',
        'order': 'name.asc,id.asc',
        'limit': '250',
        if (term.isNotEmpty)
          'or': '(name.ilike."*$term*",code.ilike."*$term*")',
      },
      fromJsonList: _parse,
    );
    if (isClosed || version != _version) return;
    result.when(
      success: (items) => emit(
        state.copyWith(options: items, loading: false, clearError: true),
      ),
      failure: (e) => emit(
        state.copyWith(
          loading: false,
          error: ExceptionMapper.map(e).messageKey.key,
        ),
      ),
    );
  }

  Future<CountryOption?> loadById(int id) async {
    final r = await _api.get<List<CountryOption>>(
      _endpoint,
      queryParameters: {
        'select': 'id,name,code,is_active',
        'id': 'eq.$id',
        'limit': '1',
      },
      fromJsonList: _parse,
    );
    return r.when(
      success: (items) {
        if (items.isEmpty) return null;
        final item = items.first;
        emit(
          state.copyWith(
            options: [item, ...state.options.where((e) => e.id != id)],
          ),
        );
        return item;
      },
      failure: (_) => null,
    );
  }

  List<CountryOption> _parse(List<dynamic> rows) => rows.map((raw) {
    final r = raw as Map<String, dynamic>;
    return CountryOption(
      int.parse(r['id'].toString()),
      r['name'] as String,
      r['code'] as String,
      r['is_active'] as bool? ?? true,
    );
  }).toList();
}
