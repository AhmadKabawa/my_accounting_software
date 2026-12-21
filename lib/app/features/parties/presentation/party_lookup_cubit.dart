import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';
import 'package:accounting_software/app/features/parties/presentation/party_access.dart';

class PartyLookupArgs {
  const PartyLookupArgs({this.kind, this.supplierId, this.filterRoleKind});
  /// Null is the unified-party selector.
  final PartyReferenceKind? kind;
  final int? supplierId;
  final PartyKind? filterRoleKind;
}

class PartyLookupState extends Equatable {
  const PartyLookupState({
    this.search = '',
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
    this.loading = false,
    this.failure,
  });
  final String search;
  final List<PartyReference> items;
  final int page;
  final bool hasMore;
  final bool loading;
  final Failure? failure;
  @override
  List<Object?> get props => [search, items, page, hasMore, loading, failure];
}

class PartyLookupCubit extends Cubit<PartyLookupState> {
  PartyLookupCubit(this.repository, this.access, this.args)
      : super(const PartyLookupState());
  final PartiesRepository repository;
  final PartyAccess access;
  final PartyLookupArgs args;
  Timer? _timer;
  int _sequence = 0;

  bool get canRead => access.partiesRead &&
      (args.filterRoleKind == null || access.read(args.filterRoleKind!)) &&
      (args.kind != PartyReferenceKind.invoice || access.invoicesRead);

  Future<void> load({bool append = false}) async {
    if (append && (state.loading || !state.hasMore)) return;
    _timer?.cancel();
    final sequence = ++_sequence;
    final query = state.search;
    final previous = append ? state.items : <PartyReference>[];
    final page = append ? state.page + 1 : 1;
    emit(PartyLookupState(
      search: query, items: previous, page: page, loading: true,
    ));
    if (!canRead) {
      emit(PartyLookupState(
        search: query, failure: const PermissionFailure(),
      ));
      return;
    }
    final result = await _request(query, page);
    if (isClosed || sequence != _sequence) return;
    if (!canRead) {
      emit(PartyLookupState(search: query, failure: const PermissionFailure()));
      return;
    }
    result.fold(
      (failure) => emit(PartyLookupState(
        search: query, items: previous, failure: failure,
      )),
      (data) => emit(PartyLookupState(
        search: query, page: page,
        items: List.unmodifiable([...previous, ...data.items]),
        hasMore: data.hasNextPage,
      )),
    );
  }

  Future<Either<Failure, PaginatedResult<PartyReference>>> _request(
    String query, int page,
  ) async {
    final filterRoleKind = args.filterRoleKind;
    if (filterRoleKind != null) {
      final roles = await repository.roles(filterRoleKind, PartyQuery(
        search: query, page: page,
      ));
      return roles.map((data) => PaginatedResult(
        items: [
          for (final row in data.items)
            if (row.party case final party?)
              PartyReference(id: row.partyId, label: party.draft.name,
                code: row.draft.code ?? party.draft.phone),
        ],
        totalCount: data.totalCount,
        totalIsExact: data.totalIsExact,
        currentPage: data.currentPage,
        totalPages: data.totalPages,
      ));
    }
    final kind = args.kind;
    if (kind != null) {
      return repository.references(
        kind, query, page, supplierId: args.supplierId,
      );
    }
    final parties = await repository.parties(query, page);
    return parties.map((data) => PaginatedResult(
      items: [
        for (final row in data.items)
          PartyReference(
            id: row.id, label: row.draft.name, code: row.draft.phone,
          ),
      ],
      totalCount: data.totalCount,
      currentPage: data.currentPage,
      totalPages: data.totalPages,
    ));
  }

  void search(String value) {
    if (value == state.search && !state.loading) return;
    _timer?.cancel();
    _sequence++;
    emit(PartyLookupState(search: value, loading: true));
    _timer = Timer(const Duration(milliseconds: 300), load);
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
