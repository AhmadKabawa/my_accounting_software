import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_repository.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_access.dart';

class TransferListCubit extends PagedListCubit<MoneyTransfer, TransferQuery, PagedMutationKind> {
  TransferListCubit(this.repository, this.access, FlashMessages messages)
      : super(initialQuery: const TransferQuery(), flashMessages: messages);
  final TransferRepository repository;
  final AccessCubit access;
  Object? get scope => (access.state.snapshot?.userId, access.state.selectedBranchId);

  @override
  Future<Either<Failure, PaginatedResult<MoneyTransfer>>> fetch(TransferQuery query) async {
    if (!access.can(TransferAccess.read)) return const Left(PermissionFailure());
    final before = scope;
    final result = await repository.list(query);
    if (!access.can(TransferAccess.read) || before != scope) return const Left(PermissionFailure());
    return result;
  }

  Future<void> setQuery(TransferQuery query) => applyQueryAndLoad(query);

  Future<int?> count(TransferQuery query) async => (await fetch(query.copyWith(page: 1, pageSize: 1)))
      .fold((_) => null, (rows) => rows.totalIsExact ? rows.totalCount : null);

  @override
  Future<Either<Failure, Unit>> deleteItem(MoneyTransfer item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
