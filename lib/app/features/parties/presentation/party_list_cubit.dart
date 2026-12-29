import 'dart:async';
import 'package:accounting_software/app/core/foundation/types/bulk_result.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';
import 'package:accounting_software/app/features/parties/presentation/party_access.dart';
import 'package:accounting_software/app/features/parties/presentation/party_stats_cubit.dart';

class PartyListRow extends Equatable {
  const PartyListRow(this.role, this.balances, this.balanceFailure);
  final PartyRole role;
  final List<PartyBalance> balances;
  final Failure? balanceFailure;
  @override
  List<Object?> get props => [role, balances, balanceFailure];
}

class PartyListCubit
    extends PagedListCubit<PartyListRow, PartyQuery, PagedMutationKind> {
  PartyListCubit(
    this.repository, this.access, this.kind, FlashMessages messages,
  ) : super(initialQuery: const PartyQuery(), flashMessages: messages);
  final PartiesRepository repository;
  final PartyAccess access;
  final PartyKind kind;
  late final stats = PartyStatsCubit(repository, access, kind);
  PartyQuery? _queryReusingStats;

  @override
  Future<Either<Failure, PaginatedResult<PartyListRow>>> fetch(
    PartyQuery query,
  ) async {
    final mayReuseStats = _queryReusingStats == query;
    _queryReusingStats = null;
    if (!access.read(kind)) {
      stats.invalidate();
      return const Left(PermissionFailure());
    }
    if (query.balanceFilter != PartyBalanceFilter.all) {
      return _fetchByBalance(query);
    }
    final request = repository.roles(kind, query);
    if (!mayReuseStats || !stats.canReuse(query)) {
      unawaited(stats.load(query));
    }
    final response = await request;
    return response.fold<Future<Either<Failure, PaginatedResult<PartyListRow>>>>(
      (failure) async => Left(failure), (rows) async {
      if (!access.read(kind) || isClosed) {
        return const Left(PermissionFailure());
      }
      if (rows.items.any((row) => row.draft.kind != kind)) {
        return const Left(UnexpectedFailure());
      }
      final balances = access.balancesRead
          ? await repository.balances(
              rows.items.map((row) => row.partyId).toSet().toList(),
            )
          : const Right<Failure, List<PartyBalance>>([]);
      if (!access.read(kind) || isClosed) {
        return const Left(PermissionFailure());
      }
      final byParty = <int, List<PartyBalance>>{};
      Failure? balanceFailure;
      balances.fold(
        (failure) => balanceFailure = failure,
        (items) {
          for (final balance in items) {
            (byParty[balance.partyId] ??= []).add(balance);
          }
        },
      );
      return Right(PaginatedResult(
        items: [
          for (final row in rows.items)
            PartyListRow(row, List.unmodifiable(byParty[row.partyId] ?? []),
                balanceFailure),
        ],
        totalCount: rows.totalCount,
        totalIsExact: rows.totalIsExact,
        currentPage: rows.currentPage,
        totalPages: rows.totalPages,
      ));
    });
  }

  /// No server join contract is available for filtering roles by signed
  /// balances. Walk all matching server pages (not just the visible page)
  /// and keep exact count/paging; never sum currencies or treat absence as zero.
  Future<Either<Failure, PaginatedResult<PartyListRow>>> _fetchByBalance(
    PartyQuery query,
  ) async {
    if (!access.balancesRead) {
      stats.invalidate();
      return const Left(PermissionFailure());
    }
    final version = stats.beginFilteredLoad();
    final selected = <PartyListRow>[];
    final seen = <int>{};
    var all = 0, active = 0, inactive = 0, page = 1;
    final start = (query.page - 1) * query.pageSize;
    var eligible = 0;
    Either<Failure, PaginatedResult<PartyListRow>> fail(Failure failure) {
      stats.finishFilteredLoad(version, const {});
      return Left(failure);
    }
    while (true) {
      if (isClosed || !access.read(kind) || !access.balancesRead) {
        return fail(const PermissionFailure());
      }
      final response = await repository.roles(kind, query.copyWith(
        clearActive: true, balanceFilter: PartyBalanceFilter.all,
        page: page, pageSize: 100,
      ));
      final roles = response.fold<PaginatedResult<PartyRole>?>(
        (_) => null, (value) => value,
      );
      if (roles == null) return response.fold(fail, (_) => fail(const UnexpectedFailure()));
      if (roles.items.any((row) => row.draft.kind != kind)) {
        return fail(const UnexpectedFailure());
      }
      if (isClosed || !access.read(kind) || !access.balancesRead) {
        return fail(const PermissionFailure());
      }
      final result = await repository.balances(
        roles.items.map((row) => row.partyId).toSet().toList(),
      );
      if (isClosed || !access.read(kind) || !access.balancesRead) {
        return fail(const PermissionFailure());
      }
      final balances = result.fold<List<PartyBalance>?>((_) => null, (items) => items);
      if (balances == null) return result.fold(fail, (_) => fail(const UnexpectedFailure()));
      final byParty = <int, List<PartyBalance>>{};
      for (final item in balances) {
        (byParty[item.partyId] ??= []).add(item);
      }
      for (final role in roles.items) {
        if (!seen.add(role.id)) continue;
        final rows = byParty[role.partyId] ?? const <PartyBalance>[];
        final matches = rows.any((row) => query.balanceFilter == PartyBalanceFilter.owes
            ? row.balance.isPositive : row.balance.isNegative);
        if (!matches) continue;
        all++;
        if (role.active) { active++; } else { inactive++; }
        if (query.active != null && role.active != query.active) continue;
        if (eligible >= start && selected.length < query.pageSize) {
          selected.add(PartyListRow(role, List.unmodifiable(rows), null));
        }
        eligible++;
      }
      if (!roles.hasNextPage && (roles.totalIsExact || roles.items.length < 100)) break;
      if (roles.items.isEmpty) return fail(const UnexpectedFailure());
      page++;
    }
    stats.finishFilteredLoad(version, {'all': all, 'active': active, 'inactive': inactive});
    return Right(PaginatedResult(
      items: selected, totalCount: eligible, currentPage: query.page,
      totalPages: eligible == 0 ? 1 : (eligible / query.pageSize).ceil(),
    ));
  }

  Future<Either<Failure, Unit>> _status(PartyListRow row, bool active) async {
    if (row.role.draft.kind != kind || !access.write(kind)) return const Left(PermissionFailure());
    return (await repository.setActive(kind, row.role.id, active))
        .map((_) => unit);
  }

  Future<Either<Failure, Unit>> setActive(PartyListRow row, bool active) =>
      runMutation(
        () => _status(row, active), kind: PagedMutationKind.statusChanged,
        successMessage: PartyKeys.statusUpdated, flashFailure: true,
        rowId: row.role.id,
      );

  Future<BulkResult<PartyListRow>> bulkStatus(
    Iterable<PartyListRow> rows, bool active,
  ) => runBulk(
    items: rows, action: (row) => _status(row, active),
    kind: PagedMutationKind.statusChanged, successMessage: PartyKeys.statusUpdated,
  );

  Future<void> setQuery(PartyQuery query) {
    final current = state.query;
    // Status selection only changes the rows, not their independent counts.
    // Opt in for this one load; explicit refresh and mutations still reload.
    final sameDataset = query.balanceFilter == PartyBalanceFilter.all &&
        query.copyWith(page: current.page, clearActive: true) ==
            current.copyWith(clearActive: true);
    _queryReusingStats = sameDataset ? query : null;
    return applyQueryAndLoad(query);
  }

  @override
  Future<void> close() async {
    await super.close();
    await stats.close();
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(PartyListRow item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
