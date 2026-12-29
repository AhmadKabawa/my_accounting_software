import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/payroll/data/payroll_remote.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll.dart';
import 'package:accounting_software/app/features/finance/payroll/domain/payroll_query.dart';

class PayrollListCubit
    extends PagedListCubit<PayrollEmployee, PayrollQuery, PagedMutationKind> {
  PayrollListCubit(
    this.remote,
    this.branch,
    DateTime? month,
    FlashMessages messages,
  ) : super(
        initialQuery: PayrollQuery(month: month),
        flashMessages: messages,
      );

  final PayrollRemote remote;
  final int branch;
  int _request = 0;
  ({
    PayrollQuery query,
    PaginatedResult<PayrollEmployee> page,
    PayrollData payload,
  })? _snapshot;

  /// Only metadata belonging to the page currently displayed is usable.
  PayrollData? get data {
    final snapshot = _snapshot;
    return snapshot != null && snapshot.query == state.query &&
        identical(snapshot.page, state.result) ? snapshot.payload : null;
  }

  bool get canUseRows =>
      state.status == PagedListStatus.ready && state.failure == null && data != null;

  @override
  void applyQuery(PayrollQuery query) {
    if (query != state.query) _request++;
    if (query.month != state.query.month) {
      // Old-month rows and monetary metadata must not remain under a new month.
      selection.clear();
      emit(state.copyWith(query: query, clearResult: true, clearFailure: true));
      return;
    }
    super.applyQuery(query);
  }

  @override
  void searchChanged(String value) {
    // Core invalidates the active page immediately, before its debounced load.
    _request++;
    super.searchChanged(value);
  }


  @override
  Future<Either<Failure, PaginatedResult<PayrollEmployee>>> fetch(
    PayrollQuery query,
  ) async {
    final request = ++_request;
    final result = await remote.page(branch, query);
    return result.toEither().map((payload) {
      final count = payload.employeeCount;
      final page = count == null
          ? query.pageSnapshot(payload)
          : PaginatedResult(
              items: payload.employees,
              totalCount: count,
              currentPage: query.page,
              totalPages: (count + query.pageSize - 1) ~/ query.pageSize,
            );
      if (!isClosed && request == _request && state.query == query) {
        _snapshot = (query: query, page: page, payload: payload);
      }
      return page;
    });
  }

  Future<void> change(PayrollQuery query) => applyQueryAndLoad(query);

  @override
  Future<Either<Failure, Unit>> deleteItem(PayrollEmployee item) async =>
      const Left(PermissionFailure());

  @override
  AppKey get deletedMessageKey => CommonKeys.unavailable;

  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
