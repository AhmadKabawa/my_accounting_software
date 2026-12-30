import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import '../domain/audit.dart';
import '../domain/audit_query.dart';
import './audit_keys.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:dartz/dartz.dart';

class AuditListCubit
    extends PagedListCubit<AuditRecord, AuditQuery, PagedMutationKind> {
  AuditListCubit(this.repo, this.access, FlashMessages messages)
    : branch = access.state.selectedBranchId,
      user = access.state.snapshot?.userId,
      super(initialQuery: const AuditQuery(), flashMessages: messages);
  final AuditRepository repo;
  late final reads = AuditReads(repo, () => allowed);
  final AccessCubit access;
  final int? branch;
  final String? user;
  bool get allowed =>
      !isClosed &&
      access.state.isReady &&
      user == access.state.snapshot?.userId &&
      access.can(Permissions.audit.view);
  @override
  Future<Either<Failure, PaginatedResult<AuditRecord>>> fetch(
    AuditQuery q,
  ) async {
    if (!allowed) return const Left(PermissionFailure());
    try {
      final result = await reads.fetch(q);
      return allowed ? Right(result) : const Left(PermissionFailure());
    } on Failure catch (e) {
      return Left(e);
    } catch (_) {
      return const Left(UnexpectedFailure());
    }
  }

  Future<void> setQuery(AuditQuery query) => applyQueryAndLoad(query);
  Future<int?> count(AuditQuery q) async {
    if (!allowed) return null;
    try {
      final result = await reads.fetch(q.change(pageSize: 1));
      return allowed && result.totalIsExact ? result.totalCount : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(AuditRecord item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => AuditKeys.title;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
