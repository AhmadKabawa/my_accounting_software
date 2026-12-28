import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import '../domain/statement_export_data.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:dio/dio.dart';
import 'package:dartz/dartz.dart';

import '../data/statement_documents_repository.dart';
import '../data/statement_repository.dart';
import '../domain/party_statement.dart';
import '../domain/statement_access.dart';
import '../domain/statement_documents.dart';
import '../domain/statement_query.dart';

class StatementListCubit
    extends
        PagedListCubit<StatementMovement, StatementQuery, PagedMutationKind> {
  StatementListCubit({
    required this.repository,
    required this.documentsRepository,
    required this.access,
    required this.party,
    required this.currencies,
    required StatementQuery initial,
    required FlashMessages messages,
  }) : super(initialQuery: initial, flashMessages: messages);

  final StatementRepository repository;
  final StatementDocumentsRepository documentsRepository;
  final AccessCubit access;
  final StatementParty party;
  final List<StatementCurrency> currencies;
  StatementTotals? totals;
  Either<Failure, List<StatementOpenDocument>>? documents;
  Either<Failure, List<StatementAdvance>>? advances;
  CancelToken? _token;
  StatementQuery? _loaded;

  StatementCurrency get currency =>
      currencies.firstWhere((c) => c.id == state.query.currencyId);
  bool get canRead =>
      access.state.isReady && StatementAccess.canRead(access.state.snapshot);
  Set<int> get operableBranches => {
    if (access.can(StatementAccess.applyAdvance))
      for (final b in access.state.snapshot?.viewableBranches ?? [])
        if (b.canOperate) b.id,
  };
  Money? get advanceBalance => advances?.fold(
    (_) => null,
    (rows) => StatementAdvance.balance(currency.id, rows),
  );

  @override
  Future<Either<Failure, PaginatedResult<StatementMovement>>> fetch(
    StatementQuery query,
  ) async {
    if (!canRead) return const Left(PermissionFailure());
    final snapshot = access.state.snapshot;
    _token?.cancel();
    final token = _token = CancelToken();
    final data = await repository.statement(
      party.id,
      query.currencyId,
      query.period,
      cancelToken: token,
    );
    if (isClosed ||
        token.isCancelled ||
        !canRead ||
        snapshot != access.state.snapshot)
      return const Left(PermissionFailure());
    final failure = data.fold((f) => f, (_) => null);
    if (failure != null) return Left(failure);
    final open = await documentsRepository.openDocuments(
      party.id,
      query.currencyId,
      cancelToken: token,
    );
    if (isClosed ||
        token.isCancelled ||
        !canRead ||
        snapshot != access.state.snapshot)
      return const Left(PermissionFailure());
    final advanceRows = access.can(StatementAccess.readAdvances)
        ? await documentsRepository.advances(
            party.id,
            query.currencyId,
            cancelToken: token,
          )
        : const Left<Failure, List<StatementAdvance>>(PermissionFailure());
    if (isClosed ||
        token.isCancelled ||
        !canRead ||
        snapshot != access.state.snapshot)
      return const Left(PermissionFailure());
    totals = data.fold((_) => null, (value) => value)!;
    documents = open;
    advances = advanceRows;
    _loaded = query;
    final rows = _filter(totals!, query);
    return Right(
      PaginatedResult(
        items: rows
            .skip((query.page - 1) * query.pageSize)
            .take(query.pageSize)
            .toList(),
        totalCount: rows.length,
        currentPage: query.page,
        totalPages: rows.isEmpty ? 1 : (rows.length / query.pageSize).ceil(),
      ),
    );
  }

  static List<StatementMovement> _filter(
    StatementTotals totals,
    StatementQuery query,
  ) => totals.filter(
    sort: query.sort,
    ascending: query.ascending,
    type: query.type,
    search: query.search,
  );

  bool get canExport =>
      canRead &&
      state.status == PagedListStatus.ready &&
      _loaded == state.query &&
      totals != null;

  StatementExportData? exportData() {
    if (!canExport) return null;
    final totals = this.totals!;
    final query = state.query;
    return StatementExportData(
      query: query,
      party: party,
      currency: currency,
      totals: totals,
      rows: _filter(totals, query),
    );
  }

  bool get hasCurrentData =>
      _loaded?.currencyId == state.query.currencyId &&
      _loaded?.period == state.query.period;

  @override
  void applyQuery(StatementQuery query) {
    if (query.currencyId != state.query.currencyId ||
        query.period != state.query.period) {
      totals = null;
      documents = null;
      advances = null;
      _loaded = null;
      emit(state.copyWith(query: query, clearResult: true, clearFailure: true));
    } else {
      super.applyQuery(query);
    }
  }

  Future<void> setQuery(StatementQuery query) => applyQueryAndLoad(query);
  @override
  Future<Either<Failure, Unit>> deleteItem(StatementMovement row) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  @override
  Future<void> close() {
    _token?.cancel();
    return super.close();
  }
}
