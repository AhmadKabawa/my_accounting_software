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
    return result.toEither().map((payload) {
      if (!isClosed && state.query == query) data = payload;
      if (payload.exactCount case final count?) {
        return query.paginate(payload.periods, serverCount: count);
      }
      final term = query.search.trim().toLowerCase();
      final rows =
          payload.periods
              .where(
                (row) =>
                    (query.filter == null || query.filter == row.status) &&
                    (row.label.toLowerCase().contains(term) ||
                        row.id.toString() == term),
              )
              .toList()
            ..sort((a, b) {
              final primary = switch (query.sort) {
                RevaluationSort.end => a.end.compareTo(b.end),
                RevaluationSort.name => a.label.toLowerCase().compareTo(
                  b.label.toLowerCase(),
                ),
                RevaluationSort.status => (a.status?.index ?? -1).compareTo(
                  b.status?.index ?? -1,
                ),
              };
              return primary == 0
                  ? b.id.compareTo(a.id)
                  : query.ascending
                  ? primary
                  : -primary;
            });
      return query.paginate(rows);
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
