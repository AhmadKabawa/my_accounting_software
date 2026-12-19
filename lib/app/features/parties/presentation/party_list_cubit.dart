import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';
import 'package:accounting_software/app/features/parties/presentation/party_access.dart';

class PartyListState extends Equatable {
  const PartyListState({
    this.query = const PartyQuery(),
    this.loading = true,
    this.rows,
    this.failure,
    this.balances = const [],
    this.balanceFailure,
  });
  final PartyQuery query;
  final bool loading;
  final PaginatedResult<PartyRole>? rows;
  final Failure? failure;
  final List<PartyBalance> balances;
  final Failure? balanceFailure;
  @override
  List<Object?> get props => [
    query, loading, rows, failure, balances, balanceFailure,
  ];
}

class PartyListCubit extends Cubit<PartyListState> {
  PartyListCubit(this.repository, this.access, this.kind)
      : super(const PartyListState());
  final PartiesRepository repository;
  final PartyAccess access;
  final PartyKind kind;
  Timer? _debounce;
  int _sequence = 0;

  Future<void> load([PartyQuery? query]) async {
    _debounce?.cancel();
    final sequence = ++_sequence;
    final next = query ?? state.query;
    emit(PartyListState(query: next));
    if (!access.read(kind)) {
      emit(PartyListState(
        query: next, loading: false, failure: const PermissionFailure(),
      ));
      return;
    }
    final result = await repository.roles(kind, next);
    if (isClosed || sequence != _sequence) return;
    result.fold(
      (failure) => emit(PartyListState(
        query: next, loading: false, failure: failure,
      )),
      (rows) => emit(PartyListState(query: next, loading: false, rows: rows)),
    );
    final rows = state.rows;
    if (rows == null || !access.balancesRead) return;
    final balances = await repository.balances(
      rows.items.map((row) => row.partyId).toSet().toList(),
    );
    if (isClosed || sequence != _sequence || !access.read(kind)) return;
    balances.fold(
      (failure) => emit(PartyListState(
        query: next, loading: false, rows: rows, balanceFailure: failure,
      )),
      (items) => emit(PartyListState(
        query: next, loading: false, rows: rows, balances: items,
      )),
    );
  }

  void search(String value) {
    _debounce?.cancel();
    _sequence++;
    final query = state.query.copyWith(search: value, page: 1);
    emit(PartyListState(query: query));
    _debounce = Timer(const Duration(milliseconds: 300), () => load(query));
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
