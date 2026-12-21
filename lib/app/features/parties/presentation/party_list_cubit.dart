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

  @override
  Future<Either<Failure, PaginatedResult<PartyListRow>>> fetch(
    PartyQuery query,
  ) async {
    if (!access.read(kind)) {
      return const Left(PermissionFailure());
    }
    final request = repository.roles(kind, query);
    unawaited(stats.load(query));
    final response = await request;
    return response.fold<Future<Either<Failure, PaginatedResult<PartyListRow>>>>(
      (failure) async => Left(failure), (rows) async {
      if (!access.read(kind) || isClosed) {
        return const Left(PermissionFailure());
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

  Future<Either<Failure, Unit>> _status(PartyListRow row, bool active) async {
    if (!access.write(kind)) return const Left(PermissionFailure());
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

  Future<void> setQuery(PartyQuery query) => applyQueryAndLoad(query);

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
