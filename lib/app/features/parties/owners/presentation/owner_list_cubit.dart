import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_failure.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_access.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';

class OwnerListCubit extends PagedListCubit<Owner, OwnerQuery, PagedMutationKind> {
  OwnerListCubit(this.repository, this.access, FlashMessages messages)
      : super(initialQuery: const OwnerQuery(), flashMessages: messages);
  final OwnerRepository repository;
  final AccessCubit access;

  @override
  Future<Either<Failure, PaginatedResult<Owner>>> fetch(OwnerQuery query) async {
    if (!OwnerAccess.canRead(access)) return const Left(PermissionFailure());
    final user = access.state.snapshot?.userId;
    final result = await repository.list(query);
    if (!OwnerAccess.canRead(access) || user != access.state.snapshot?.userId) {
      return const Left(PermissionFailure());
    }
    return result;
  }

  Future<void> setQuery(OwnerQuery query) => applyQueryAndLoad(query);

  Future<int?> count(OwnerQuery query) async => (await fetch(query.copyWith(
    page: 1, pageSize: 1,
  ))).fold((_) => null, (rows) => rows.totalIsExact ? rows.totalCount : null);

  Future<Either<Failure, Unit>> setActive(Owner owner, bool active) async {
    var pending = false;
    final result = await runMutation(() async {
        final user = access.state.snapshot?.userId;
        bool canContinue() => !isClosed && user == access.state.snapshot?.userId && OwnerAccess.canWrite(access);
        if (!canContinue()) return const Left(PermissionFailure());
        final result = await repository.update(owner, OwnerDraft(
          partyId: owner.draft.partyId, percentage: owner.draft.percentage, active: active,
        ), canContinue: canContinue);
        if (!canContinue()) return const Left(PermissionFailure());
        return result.fold((failure) {
          pending = failure is OwnerWritePending;
          return Left(pending ? const ValidationFailure(messageKey: OwnerKeys.pending) : failure);
        }, (_) => const Right(unit));
      }, kind: PagedMutationKind.statusChanged,
        successMessage: PartyKeys.statusUpdated, flashFailure: true, rowId: owner.id);
    if (pending && !isClosed) await refresh();
    return result;
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(Owner item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
