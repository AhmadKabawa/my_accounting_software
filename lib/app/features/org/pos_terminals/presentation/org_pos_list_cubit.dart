import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart'
    show MessageType;
import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';

import '../domain/org_pos_models.dart';
import '../domain/org_pos_repository.dart';
import 'localization/org_pos_keys.dart';

bool canConfigurePos(AccessCubit access, int branch) =>
    access.state.selectedBranchId == branch &&
    access.canOperate(Permissions.pos.manage);

class OrgPosListCubit
    extends PagedListCubit<OrgPosRow, OrgPosQuery, PagedMutationKind> {
  OrgPosListCubit(
    this.repository,
    this.access,
    this.branch,
    this.tab,
    this._messages,
  ) : super(
        initialQuery: OrgPosQuery(
          sort: SortCriteria.single(
            tab == OrgPosTab.terminals
                ? OrgPosSort.name
                : OrgPosSort.employeeName,
          ),
        ),
        flashMessages: _messages,
      );

  final OrgPosRepository repository;
  final AccessCubit access;
  final int branch;
  final OrgPosTab tab;
  final FlashMessages _messages;
  final counts = ValueNotifier<Map<OrgPosStatus, int>?>(null);
  int _loadVersion = 0;

  bool get canManage => canConfigurePos(access, branch);

  Future<void> setQuery(OrgPosQuery query) => applyQueryAndLoad(query);

  @override
  AppKey get deletedMessageKey => OrgPosKeys.updated;

  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;

  @override
  Future<Either<Failure, Unit>> deleteItem(OrgPosRow item) async =>
      const Left(PermissionFailure());

  @override
  Future<Either<Failure, PaginatedResult<OrgPosRow>>> fetch(
    OrgPosQuery query,
  ) async {
    final version = ++_loadVersion;
    if (!canManage) return const Left(PermissionFailure());
    if (tab == OrgPosTab.cashiers && query.terminal == null) {
      counts.value = null;
      return const Right(
        PaginatedResult(
          items: [],
          totalCount: 0,
          currentPage: 1,
          totalPages: 0,
        ),
      );
    }
    counts.value = null;
    final result = await repository.list(branch, tab, query);
    if (!isClosed && version == _loadVersion && canManage) {
      counts.value = result.fold((_) => null, (page) => page.counts);
    }
    return result.map((page) => page.rows);
  }

  Future<void> saved() {
    _messages.post(OrgPosKeys.saved, MessageType.success);
    return reloadAfterMutation(PagedMutationKind.updated);
  }

  Future<Either<Failure, Unit>> setStatus(OrgPosTerminal row) async {
    if (!canManage) return const Left(PermissionFailure());
    return runMutation(
      () => repository.setStatus(branch, row.id, !row.active),
      kind: PagedMutationKind.statusChanged,
      successMessage: OrgPosKeys.updated,
      rowId: row.id,
    );
  }

  Future<Either<Failure, Unit>> assign(
    OrgPosReference<int> terminal,
    OrgPosCashier row,
    OrgPosAssignment action,
  ) async {
    final userId = row.userId;
    if (!canManage || userId == null) return const Left(PermissionFailure());
    return runMutation(
      () => repository.changeAssignment(branch, terminal.id, userId, action),
      kind: PagedMutationKind.updated,
      successMessage: OrgPosKeys.updated,
      rowId: row.id,
    );
  }

  @override
  Future<void> close() {
    counts.dispose();
    return super.close();
  }
}
