import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_access.dart';

class PartyStatsState extends Equatable {
  const PartyStatsState({this.counts = const {}, this.loading = false});
  final Map<String, int?> counts;
  final bool loading;
  @override
  List<Object?> get props => [counts, loading];
}

/// Count role records using the exact server pagination count, not page rows.
class PartyStatsCubit extends Cubit<PartyStatsState> {
  PartyStatsCubit(this.repository, this.access, this.kind)
    : super(const PartyStatsState());
  final PartiesRepository repository;
  final PartyAccess access;
  final PartyKind kind;
  int _version = 0;
  PartyQuery? _completedQuery;
  Object? _completedScope;

  PartyQuery _countQuery(PartyQuery query) =>
      query.copyWith(page: 1, pageSize: 1, clearActive: true);

  bool canReuse(PartyQuery query) =>
      access.read(kind) &&
      _completedScope != null &&
      _completedScope == access.scopeKey?.call() &&
      _completedQuery == _countQuery(query) &&
      !state.loading &&
      state.counts.length == 3 &&
      state.counts.values.every((count) => count != null);

  void invalidate() {
    _version++;
    _completedQuery = null;
    _completedScope = null;
    if (!isClosed) emit(const PartyStatsState());
  }

  int beginFilteredLoad() {
    _completedQuery = null;
    _completedScope = null;
    final version = ++_version;
    emit(const PartyStatsState(loading: true));
    return version;
  }

  void finishFilteredLoad(int version, Map<String, int?> counts) {
    if (isClosed || version != _version) return;
    emit(access.read(kind) && access.balancesRead
        ? PartyStatsState(counts: Map.unmodifiable(counts))
        : const PartyStatsState());
  }

  Future<void> load(PartyQuery query) async {
    final version = ++_version;
    final scope = access.scopeKey?.call();
    _completedQuery = null;
    _completedScope = null;
    if (!access.read(kind)) {
      emit(const PartyStatsState());
      return;
    }
    emit(const PartyStatsState(loading: true));
    final base = _countQuery(query);
    final requests = {
      'all': base,
      'active': base.copyWith(active: true),
      'inactive': base.copyWith(active: false),
    };
    final entries = await Future.wait(requests.entries.map((entry) async {
      try {
        final result = await repository.roles(kind, entry.value);
        return MapEntry(entry.key, result.fold<int?>(
          (_) => null, (page) => page.totalIsExact ? page.totalCount : null,
        ));
      } catch (_) {
        return MapEntry<String, int?>(entry.key, null);
      }
    }));
    if (isClosed || version != _version) return;
    if (!access.read(kind) || scope != access.scopeKey?.call()) {
      emit(const PartyStatsState());
      return;
    }
    _completedQuery = base;
    _completedScope = scope;
    emit(PartyStatsState(counts: Map.unmodifiable(Map.fromEntries(entries))));
  }
}
