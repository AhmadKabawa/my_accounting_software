import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import '../domain/cash.dart';
import '../domain/cash_query.dart';
import './cash_keys.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:dartz/dartz.dart';

class CashCountListCubit
    extends PagedListCubit<CashCountRecord, CashCountQuery, PagedMutationKind> {
  CashCountListCubit(this.repo, this.access, FlashMessages messages)
    : branch = access.state.selectedBranchId,
      user = access.state.snapshot?.userId,
      super(initialQuery: const CashCountQuery(), flashMessages: messages);
  final CashCountRepository repo;
  final AccessCubit access;
  final int? branch;
  final String? user;
  bool get allowed =>
      !isClosed &&
      access.state.isReady &&
      user == access.state.snapshot?.userId &&
      access.can(Permissions.reconcile.cash) &&
      branch != null &&
      branch == access.state.selectedBranchId &&
      access.canOperateInSelectedBranch;
  bool get canReverse =>
      allowed &&
      (access.can(Permissions.accounting.post) ||
          access.can(Permissions.pos.manage));

  @override
  Future<Either<Failure, PaginatedResult<CashCountRecord>>> fetch(
    CashCountQuery q,
  ) async {
    if (!allowed) return const Left(PermissionFailure());
    try {
      final result = await repo.list(q, branch);
      return allowed ? Right(result) : const Left(PermissionFailure());
    } on Failure catch (e) {
      return Left(e);
    } catch (_) {
      return const Left(UnexpectedFailure());
    }
  }

  Future<List<CashAccount>> loadAccounts() async {
    if (!allowed) throw const PermissionFailure();
    final rows = await repo.accounts(branch!);
    if (!allowed) throw const PermissionFailure();
    return rows;
  }

  Future<void> setQuery(CashCountQuery query) => applyQueryAndLoad(query);
  Future<int?> count(CashCountQuery q) async {
    if (!allowed) return null;
    try {
      final result = await repo.list(q.change(pageSize: 1), branch);
      return allowed && result.totalIsExact ? result.totalCount : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(CashCountRecord item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CashCountKeys.title;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
