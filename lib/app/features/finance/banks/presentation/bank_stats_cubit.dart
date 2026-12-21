import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';

class BankStatsState extends Equatable {
  const BankStatsState({
    this.counts = const {},
    this.loading = false,
  });

  final Map<String, int?> counts;
  final bool loading;

  BankStatsState copyWith({
    Map<String, int?>? counts,
    bool? loading,
  }) => BankStatsState(
    counts: counts ?? this.counts,
    loading: loading ?? this.loading,
  );

  @override
  List<Object?> get props => [counts, loading];
}

/// Reads exact server totals; page item lengths are never used as counters.
class BankStatsCubit extends Cubit<BankStatsState> {
  BankStatsCubit(
    this._repository, {
    this.bankId,
  }) : super(const BankStatsState());

  final BanksRepository _repository;
  final int? bankId;
  int _requestVersion = 0;
  BankQuery _lastQuery = const BankQuery();

  Future<void> load(BankQuery query) async {
    _lastQuery = query;
    final version = ++_requestVersion;
    emit(state.copyWith(loading: true));

    final requests = <String, BankQuery>{
      'all': query.copyWith(
        page: 1,
        pageSize: 1,
        clearActive: true,
      ),
      'active': query.copyWith(
        page: 1,
        pageSize: 1,
        active: true,
      ),
      'inactive': query.copyWith(
        page: 1,
        pageSize: 1,
        active: false,
      ),
    };

    final entries = await Future.wait(
      requests.entries.map((entry) async {
        try {
          final result = bankId == null
              ? await _repository.banks(entry.value)
              : await _repository.accounts(bankId!, entry.value);
          return MapEntry(
            entry.key,
            result.fold<int?>(
              (_) => null,
              (page) => page.totalCount,
            ),
          );
        } catch (_) {
          return MapEntry(entry.key, null);
        }
      }),
    );

    if (isClosed || version != _requestVersion) return;
    emit(BankStatsState(counts: Map.unmodifiable(Map.fromEntries(entries))));
  }

  Future<void> refresh() => load(_lastQuery);

  @override
  Future<void> close() {
    _requestVersion++;
    return super.close();
  }
}
