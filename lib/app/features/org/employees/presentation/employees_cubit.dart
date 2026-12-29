import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/org/employees/data/employees_repository.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee_access.dart';

class EmployeesCubit
    extends PagedListCubit<Employee, EmployeeQuery, PagedMutationKind> {
  EmployeesCubit(this.repository, this.access, FlashMessages messages)
    : super(initialQuery: const EmployeeQuery(), flashMessages: messages);
  final EmployeesRepository repository;
  final AccessCubit access;
  bool get canAdd =>
      EmployeeAccess.canManage(access) &&
      (access.state.snapshot?.branches.any((b) => b.canView && b.canOperate) ??
          false);
  bool canEdit(Employee row) =>
      canAdd &&
      EmployeeAccess.canEdit(access) &&
      row.party != null &&
      (row.branch == null || EmployeeAccess.canOperate(access, row.branch!));

  @override
  Future<Either<Failure, PaginatedResult<Employee>>> fetch(
    EmployeeQuery query,
  ) async {
    final snapshot = access.state.snapshot;
    if (!access.can(EmployeeAccess.read) || snapshot == null) {
      return const Left(PermissionFailure());
    }
    final result = await repository.list(
      query,
      snapshot.viewableBranches.map((b) => b.id).toList(),
    );
    return access.state.isReady && access.state.snapshot == snapshot
        ? result
        : const Left(PermissionFailure());
  }

  Future<void> setQuery(EmployeeQuery query) => applyQueryAndLoad(query);
  Future<void> setActive(bool? active) => setQuery(
    state.query.copyWith(active: active, clearActive: active == null, page: 1),
  );

  Future<void> setSort(String? key, bool ascending) => setQuery(
    state.query.copyWith(
      sort: key == 'name' ? EmployeeSort.name : EmployeeSort.code,
      ascending: ascending,
      page: 1,
    ),
  );

  Future<List<int?>> countByStatus(EmployeeQuery query) => Future.wait([
    for (final active in [true, false])
      fetch(query.copyWith(active: active, page: 1, pageSize: 1)).then(
        (result) => result.fold(
          (_) => null,
          (page) => page.totalIsExact ? page.totalCount : null,
        ),
      ),
  ]);

  @override
  Future<Either<Failure, Unit>> deleteItem(Employee item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
