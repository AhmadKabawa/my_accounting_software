import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_query.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';

final class SalesListCubit
    extends PagedListCubit<SalesHistoryRow, SalesQuery, Unit> {
  SalesListCubit(
    this.repository,
    FlashMessages messages, {
    required bool returns,
    Map<SalesFilter, SalesFilterOption> scope = const {},
  }) : super(
         initialQuery: SalesQuery(
           returns: returns,
           pageSize: AppConfig.defaultPageSize,
           scope: scope,
         ),
         flashMessages: messages,
       );

  final SalesRepository repository;

  Future<void> apply(SalesQuery query) => applyQueryAndLoad(query);

  @override
  Future<Either<Failure, PagedResult<SalesHistoryRow>>> fetch(
    SalesQuery query,
  ) async => (await repository.search(query)).map((result) => result.page);

  @override
  Future<Either<Failure, Unit>> deleteItem(SalesHistoryRow item) async =>
      const Left(PermissionFailure());

  @override
  AppKey get deletedMessageKey => ErrorKeys.permission;

  @override
  Unit buildMutationEffect(PagedMutationKind kind) => unit;

  Future<List<int?>> counts(SalesQuery query) async =>
      (await repository.search(query.withSize(1))).fold(
        (_) => [null, null],
        (result) => [
          query.returns ? result.secondaryCount : result.page.totalCount,
          query.returns
              ? result.page.totalCount - result.secondaryCount
              : result.secondaryCount,
        ],
      );
}
