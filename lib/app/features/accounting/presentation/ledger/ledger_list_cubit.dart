import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:dartz/dartz.dart';
import '../../domain/ledger_failure_keys.dart';
import '../../domain/ledger_models.dart';
import '../../domain/ledger_query.dart';
import '../../domain/ledger_repository.dart';
import 'ledger_access.dart';

class LedgerListCubit<T> extends PagedListCubit<T, LedgerQuery, PagedMutationKind> {
  LedgerListCubit(this.repository, this.access, this.permission, this.request, LedgerQuery query, FlashMessages messages)
      : super(initialQuery: query, flashMessages: messages);
  final LedgerRepository repository;
  final AccessCubit access;
  final Permission permission;
  final Future<Either<Failure, PaginatedResult<T>>> Function(LedgerQuery) request;
  bool _generating = false;

  @override
  Future<Either<Failure, PaginatedResult<T>>> fetch(LedgerQuery query) async {
    final scope = LedgerAccess.readScope(access.state, permission);
    if (scope == null) return const Left(PermissionFailure());
    final result = await request(query);
    return !isClosed && scope == LedgerAccess.readScope(access.state, permission)
        ? result : const Left(PermissionFailure());
  }

  Future<List<int?>> counts(LedgerQuery q, List<String?> statuses) => Future.wait([
    for (final status in statuses)
      fetch(q.copyWith(page: 1, pageSize: 1, status: status)).then(
        (r) => r.fold((_) => null, (page) => page.totalIsExact ? page.totalCount : null)),
  ]);

  Future<void> setQuery(LedgerQuery query) => applyQueryAndLoad(query);
  @override
  Future<Either<Failure, Unit>> deleteItem(T item) async => const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;

  Future<Either<Failure, int>> generateYear(int? year) async {
    if (!access.can(LedgerAccess.manage)) return const Left(PermissionFailure());
    if (_generating) return const Left(ValidationFailure(messageKey: LedgerFailureKeys.invalidState));
    if (year == null || year < 1 || year > 9998) {
      return const Left(ValidationFailure(messageKey: LedgerFailureKeys.invalidYear));
    }
    _generating = true;
    try {
      final result = await repository.generateYear(year);
      if (!isClosed) await refresh();
      return result;
    } finally {
      _generating = false;
    }
  }
}

typedef JournalListCubit = LedgerListCubit<JournalEntry>;
typedef PeriodListCubit = LedgerListCubit<FiscalPeriod>;
