import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:dartz/dartz.dart';

import '../../domain/portal_catalog_models.dart';
import '../../domain/portal_catalog_repository.dart';
import '../../domain/portal_common.dart';
import '../localization/portal_keys.dart';

class CatalogCubit
    extends
        PagedListCubit<
          PortalProductSummary,
          PortalCatalogQuery,
          PagedMutationKind
        > {
  CatalogCubit(
    this.repository,
    this.branch,
    this.audience, {
    required super.flashMessages,
  }) : super(initialQuery: const PortalCatalogQuery(limit: 25));

  final PortalCatalogRepository repository;
  final int branch;
  final PortalAudience audience;

  @override
  Future<Either<Failure, PaginatedResult<PortalProductSummary>>> fetch(
    PortalCatalogQuery query,
  ) => repository.products(branch, query, audience: audience);

  Future<void> change(PortalCatalogQuery query) =>
      applyQueryAndLoad(query.withPage(1));

  Future<List<int?>> totals(PortalCatalogQuery query, bool availability) async {
    Future<int?> count(PortalCatalogQuery q) async {
      final result = await fetch(q.copyWith(limit: 1, offset: 0));
      return result.fold(
        (_) => null,
        (page) => page.totalIsExact ? page.totalCount : null,
      );
    }

    return Future.wait([
      count(query),
      if (availability) count(query.copyWith(onlyAvailable: true)),
    ]);
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(PortalProductSummary item) async =>
      const Left(PermissionFailure());
  @override
  PortalKeys get deletedMessageKey => PortalKeys.unavailable;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
