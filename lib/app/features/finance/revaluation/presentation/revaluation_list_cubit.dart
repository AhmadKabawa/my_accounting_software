import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';

import '../data/revaluation_remote.dart';
import '../domain/revaluation.dart';
import '../domain/revaluation_query.dart';

class RevaluationListCubit
    extends
        PagedListCubit<RevaluationPeriod, RevaluationQuery, PagedMutationKind> {
  RevaluationListCubit(this.remote, this.branch, FlashMessages messages)
    : super(
        initialQuery: const RevaluationQuery(sort: RevaluationSort.end),
        flashMessages: messages,
      );

  final RevaluationRemote remote;
  final int branch;
  RevaluationData? data;

  @override
  Future<Either<Failure, PaginatedResult<RevaluationPeriod>>> fetch(
    RevaluationQuery query,
  ) async {
    final result = await remote.page(branch, query);
    return result.toEither().flatMap((payload) {
      final count = payload.exactCount;
      if (count == null) return const Left(UnexpectedFailure());
      if (!isClosed && state.query == query) data = payload;
      return Right(query.paginate(payload.periods, serverCount: count));
    });
  }

  Future<void> change(RevaluationQuery q) => applyQueryAndLoad(q);

  @override
  Future<Either<Failure, Unit>> deleteItem(RevaluationPeriod row) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unavailable;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
