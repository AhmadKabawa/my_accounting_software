import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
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
  PayrollData? data;

  @override
  Future<Either<Failure, PaginatedResult<PayrollEmployee>>> fetch(
    PayrollQuery query,
  ) async {
    final result = await remote.page(branch, query);
    return result.toEither().flatMap((payload) {
      final count = payload.employeeCount;
      if (count == null) return const Left(UnexpectedFailure());
      if (!isClosed && state.query == query) data = payload;
      return Right(
        PaginatedResult(
          items: payload.employees,
          totalCount: count,
          currentPage: query.page,
          totalPages: (count + query.pageSize - 1) ~/ query.pageSize,
        ),
      );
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
