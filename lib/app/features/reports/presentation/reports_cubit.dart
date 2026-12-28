import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_row.dart';
import 'package:accounting_software/app/features/reports/domain/report_scope.dart';
import 'package:accounting_software/app/features/reports/domain/reports_repository.dart';
import 'package:accounting_software/app/features/reports/presentation/localization/report_keys.dart';

class ReportsCubit extends PagedListCubit<ReportRow, ReportQuery, PagedMutationKind> {
  ReportsCubit(
    this.repository, this.access, this.scope, this.selectedBranch,
    FlashMessages messages, {
    DateTime? today,
  }) : super(
    initialQuery: ReportQuery.initial(today ?? DateTime.now(), selectedBranch),
    flashMessages: messages,
  );

  final ReportsRepository repository;
  final AccessCubit access;
  final ReportScope scope;
  final int? selectedBranch;

  bool get _current => !isClosed && access.state.isReady &&
      access.state.snapshot == scope.snapshot &&
      access.state.selectedBranchId == selectedBranch;

  @override
  Future<Either<Failure, PaginatedResult<ReportRow>>> fetch(ReportQuery query) async {
    if (!_current || !scope.allows(query)) {
      return const Left(PermissionFailure(messageKey: ReportKeys.denied));
    }
    if (!query.valid) return const Left(ValidationFailure());
    final result = await repository.read(query);
    if (!_current || !scope.allows(query)) {
      return const Left(PermissionFailure(messageKey: ReportKeys.denied));
    }
    return result.fold(
      (failure) => Left(switch (failure) {
        NotFoundFailure() => const NotFoundFailure(messageKey: ReportKeys.unavailable),
        PermissionFailure() || UnauthorizedFailure() =>
          const PermissionFailure(messageKey: ReportKeys.denied),
        _ => failure,
      }),
      (page) => Right(page),
    );
  }

  @override
  Future<void> load() async {
    await super.load();
    // Never preserve a previously successful page under a server denial or
    // removed backend contract, even if the local access snapshot is stale.
    if (!isClosed && (state.failure is PermissionFailure ||
        state.failure is UnauthorizedFailure || state.failure is NotFoundFailure)) {
      emit(state.copyWith(clearResult: true));
    }
  }

  @override
  Future<void> clearFilters() async {
    applyQuery(state.query.copyWith(from: initialQuery.from, through: initialQuery.through));
    await super.clearFilters();
  }

  @override
  void applyQuery(ReportQuery query) {
    if (query != state.query) {
      selection.clear();
      emit(state.copyWith(query: query, clearResult: true, clearFailure: true));
    }
  }

  @override
  void searchChanged(String value) {
    if (value != state.query.search) {
      emit(state.copyWith(clearResult: true, clearFailure: true));
    }
    super.searchChanged(value);
  }

  Future<void> setQuery(ReportQuery query) => applyQueryAndLoad(query);

  Future<void> setType(ReportType type) async {
    if (scope.types.contains(type)) await setQuery(state.query.forType(type));
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(ReportRow item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => ReportKeys.denied;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
