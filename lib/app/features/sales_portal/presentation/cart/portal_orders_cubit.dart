import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:dartz/dartz.dart';

import '../../domain/portal_cart_models.dart';
import '../../domain/portal_cart_repository.dart';
import '../localization/portal_cart_keys.dart';

class PortalOrdersCubit
    extends PagedListCubit<PortalCartSummary, PortalCartsQuery, Never> {
  PortalOrdersCubit(this.branchId, this.repository, FlashMessages messages)
    : super(initialQuery: const PortalCartsQuery(), flashMessages: messages);
  final int branchId;
  final PortalCartRepository repository;

  // Omitting day deliberately delegates "today" to the branch-local server clock.
  @override
  Future<Either<Failure, PaginatedResult<PortalCartSummary>>> fetch(
    PortalCartsQuery query,
  ) => repository.myCarts(branchId, query);

  Future<List<int?>> counts(PortalCartsQuery query) => Future.wait([
    for (final returned in [false, true]) _count(query, returned),
  ]);

  Future<int?> _count(PortalCartsQuery query, bool returned) async {
    final result = await fetch(
      query.copyWith(
        limit: 1,
        offset: 0,
        statuses: {if (returned) PortalCartStatus.returned},
      ),
    );
    return result.fold(
      (_) => null,
      (page) => page.totalIsExact ? page.totalCount : null,
    );
  }

  Future<void> filter(bool returned) => applyQueryAndLoad(
    state.query.copyWith(
      offset: 0,
      statuses: {if (returned) PortalCartStatus.returned},
    ),
  );

  Future<void> sort(String? key, bool ascending) => applyQueryAndLoad(
    state.query.copyWith(
      offset: 0,
      sort: key == 'order_no' ? PortalCartSort.orderNo : PortalCartSort.sentAt,
      ascending: ascending,
    ),
  );

  Future<void> resize(int size) =>
      applyQueryAndLoad(state.query.withPageSize(size.clamp(1, 60)));

  @override
  Future<Either<Failure, Unit>> deleteItem(PortalCartSummary item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => PortalCartKeys.orders;
  @override
  Never buildMutationEffect(PagedMutationKind kind) =>
      throw UnsupportedError('read-only');
}
