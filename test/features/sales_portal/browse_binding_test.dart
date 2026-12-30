import 'dart:async';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_catalog_models.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_catalog_repository.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_common.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/cubit/catalog_cubit.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/widgets/product_card.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Response = Either<Failure, PaginatedResult<PortalProductSummary>>;

class _Repository extends Fake implements PortalCatalogRepository {
  final calls = <(int, PortalCatalogQuery, PortalAudience)>[];
  final pending = <Completer<_Response>>[];
  @override
  Future<_Response> products(
    int branchId,
    PortalCatalogQuery query, {
    required PortalAudience audience,
  }) {
    calls.add((branchId, query, audience));
    final reply = Completer<_Response>();
    pending.add(reply);
    return reply.future;
  }

  void complete(int i, int total) => pending[i].complete(
    Right(
      PaginatedResult(
        items: const [],
        totalCount: total,
        currentPage: 1,
        totalPages: 1,
      ),
    ),
  );
}

void main() {
  late _Repository repo;
  late CatalogCubit cubit;
  setUp(() {
    repo = _Repository();
    cubit = CatalogCubit(
      repo,
      7,
      PortalAudience.customer,
      flashMessages: FlashMessages(),
    );
  });
  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
  });
  test(
    'retry and search ignore older responses and reset pagination',
    () async {
      final first = cubit.load();
      repo.pending.first.complete(const Left(NetworkFailure()));
      await first;
      expect(cubit.state.failure, isA<NetworkFailure>());
      final retry = cubit.load();
      final fresh = cubit.change(
        const PortalCatalogQuery(search: 'shoe', offset: 24),
      );
      repo.complete(2, 0);
      await fresh;
      repo.complete(1, 21);
      await retry;
      expect(cubit.state.result?.totalCount, 0);
      expect(cubit.state.query.offset, 0);
      expect(cubit.state.query.search, 'shoe');
      expect(
        repo.calls.every((r) => r.$1 == 7 && r.$3 == PortalAudience.customer),
        isTrue,
      );
    },
  );
  test('hidden availability never issues a second filtered query', () async {
    final counts = cubit.totals(cubit.initialQuery, false);
    expect(repo.calls, hasLength(1));
    repo.complete(0, 82);
    expect(await counts, [82]);
    final both = cubit.totals(cubit.initialQuery, true);
    expect(repo.calls.last.$2.onlyAvailable, isTrue);
    repo.complete(1, 82);
    repo.complete(2, 43);
    expect(await both, [82, 43]);
  });
  test('closed branch ignores delayed results', () async {
    final pending = cubit.load();
    await cubit.close();
    repo.complete(0, 42);
    await pending;
    expect(cubit.state.result, isNull);
  });
  test('customer cannot see exact quantities', () {
    expect(portalBadge(PortalExactStock(Decimal.one), customer: true), isNull);
    expect(portalBadge(const PortalHiddenStock(), customer: false), isNull);
  });
}
