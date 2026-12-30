import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';

import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';
import 'routing/admin_routes.dart';

class AdminIndexRow {
  const AdminIndexRow(
    this.id,
    this.code,
    this.name,
    this.secondary,
    this.active,
    this.system,
  );
  final String id, code;
  final String? name, secondary;
  final bool active, system;
  factory AdminIndexRow.user(AdminUser u) =>
      AdminIndexRow(u.id, u.username, u.name, u.createdAt, u.active, false);
  factory AdminIndexRow.role(AdminRole r) =>
      AdminIndexRow(r.id.toString(), r.code, r.name, null, r.active, r.system);
}

class AdminListCubit
    extends PagedListCubit<AdminIndexRow, AdminQuery, PagedMutationKind> {
  AdminListCubit(this.kind, this.repository, this.access, FlashMessages flash)
    : super(initialQuery: const AdminQuery(), flashMessages: flash);
  final AdminList kind;
  final AdminRepository repository;
  final AccessCubit access;

  @override
  Future<Either<Failure, PaginatedResult<AdminIndexRow>>> fetch(
    AdminQuery query,
  ) async {
    final scope = access.state.snapshot;
    if (!access.can(AdminRoutes.permission)) {
      return const Left(PermissionFailure());
    }
    final result = kind == AdminList.users
        ? (await repository.users(
            query,
          )).map((page) => _rows(page, AdminIndexRow.user))
        : (await repository.roles(
            query,
          )).map((page) => _rows(page, AdminIndexRow.role));
    return access.can(AdminRoutes.permission) && scope == access.state.snapshot
        ? result
        : const Left(PermissionFailure());
  }

  PaginatedResult<AdminIndexRow> _rows<T>(
    PaginatedResult<T> page,
    AdminIndexRow Function(T) convert,
  ) => PaginatedResult(
    items: page.items.map(convert).toList(),
    totalCount: page.totalCount,
    currentPage: page.currentPage,
    totalPages: page.totalPages,
    totalIsExact: page.totalIsExact,
  );

  Future<void> query(AdminQuery value) => applyQueryAndLoad(value);
  Future<List<int?>> counts(AdminQuery q) => Future.wait([
    for (final enabled in [true, false])
      fetch(q.change(active: enabled, changeActive: true, pageSize: 1)).then(
        (result) => result.fold(
          (_) => null,
          (page) => page.totalIsExact ? page.totalCount : null,
        ),
      ),
  ]);
  @override
  Future<Either<Failure, Unit>> deleteItem(AdminIndexRow item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
