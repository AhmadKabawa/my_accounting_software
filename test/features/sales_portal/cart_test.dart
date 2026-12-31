import 'dart:async';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_cart_models.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_cart_repository.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_common.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_product_models.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/cart/portal_cart_cubit.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/cart/portal_orders_cubit.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/localization/portal_cart_keys.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/pages/cart_page.dart';
import 'package:dartz/dartz.dart' show Left, Right, Either;
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/localized_app.dart';

const _version = '2026-12-30T12:09:01.123456+03:00';
const _variant = PortalVariant(
  variantId: 12,
  sku: 'X',
  stock: PortalHiddenStock(),
  selectable: true,
);
const _product = PortalProductDetails(
  id: 8,
  name: 'Boot',
  seasons: [],
  sports: [],
  genders: [],
  ageGroups: [],
  images: [],
  colors: [],
  sizes: [],
  variants: [_variant],
  materials: [],
  fabrics: [],
  care: [],
  otherBranchesEnabled: false,
);

class _Repo extends Fake implements PortalCartRepository {
  PortalCartStatus status = PortalCartStatus.returned;
  int sends = 0, branch = 3;
  Failure? failure;
  bool lost = false;
  PortalCartDraft? draft;
  Completer<void>? wait;
  PortalCart reply(String uuid) => PortalCart(
    uuid: uuid,
    status: status,
    branchId: branch,
    items: [
      PortalCartLine(
        variantId: 12,
        productId: 8,
        productName: 'Boot',
        sku: 'X',
        quantity: Decimal.one,
      ),
    ],
    createdByName: 'Seller',
    updatedAt: _version,
    currencyId: 3,
    orderNo: 17,
  );

  @override
  Future<Either<Failure, PortalCart>> cart(int branchId, String uuid) async {
    await wait?.future;
    return Right(reply(uuid));
  }

  @override
  Future<Either<Failure, PortalCart>> saveCart(
    int branchId,
    PortalCartDraft input,
  ) async {
    draft = input;
    if (failure case final f?) return Left(f);
    status = PortalCartStatus.open;
    return Right(reply(input.uuid));
  }

  @override
  Future<Either<Failure, PortalSendResult>> sendCart(String uuid) async {
    sends++;
    status = PortalCartStatus.sent;
    if (lost) return const Left(NetworkFailure());
    return Right((
      cart: reply(uuid),
      warnings: const [(variantId: 12, type: PortalWarningType.insufficient)],
    ));
  }

  final queries = <PortalCartsQuery>[];
  @override
  Future<Either<Failure, PaginatedResult<PortalCartSummary>>> myCarts(
    int branchId,
    PortalCartsQuery query,
  ) async {
    queries.add(query);
    return Right(
      PaginatedResult(
        items: const [],
        totalCount: query.statuses.isEmpty ? 17 : 4,
        currentPage: 1,
        totalPages: 1,
      ),
    );
  }
}

void main() {
  late _Repo repo;
  late PortalCartCubit cart;
  setUp(() {
    repo = _Repo();
    cart = PortalCartCubit(3, repo);
  });
  tearDown(() => cart.close());
  test(
    'consolidates selected variants, never sends an empty replacement',
    () async {
      final uuid = cart.state.uuid;
      cart.add(_product, _variant);
      cart.add(_product, _variant);
      expect(cart.state.items.single.quantity, Decimal.fromInt(2));
      cart.remove(cart.state.items.single);
      await cart.save(send: true);
      expect(repo.draft, isNull);
      cart.reset();
      expect(cart.state.uuid, isNot(uuid));
    },
  );

  test(
    'returned draft keeps exact token and sends only once with warnings',
    () async {
      await cart.load('abc');
      cart.note('hello');
      cart.select(const PortalCustomer(customerId: 21, name: 'A'));
      await Future.wait([cart.save(send: true), cart.save(send: true)]);
      expect(repo.draft!.expectedUpdatedAt, _version);
      expect(repo.draft!.customerId, 21);
      expect(repo.draft!.note, 'hello');
      expect(repo.sends, 1);
      expect(cart.state.server!.orderNo, 17);
      expect(cart.state.warnings.single.variantId, 12);
      expect(cart.state.editable, isFalse);
    },
  );
  test('save failure preserves edits and prevents send', () async {
    repo.failure = const PortalRuleFailure(PortalReason.customerInvalid);
    cart.add(_product, _variant);
    cart.note('stay');
    await cart.save(send: true);
    expect(cart.state.error, PortalCartKeys.invalidCustomer);
    expect(cart.state.note, 'stay');
    expect(cart.state.dirty, isTrue);
    expect(repo.sends, 0);
  });
  test(
    'lost send requires identity reconciliation, no second submission',
    () async {
      repo.lost = true;
      cart.add(_product, _variant);
      await cart.save(send: true);
      expect(cart.state.reconcile, isTrue);
      await cart.save(send: true);
      await cart.load(cart.state.uuid);
      expect(cart.state.status, PortalCartStatus.sent);
      expect(repo.sends, 1);
    },
  );
  test('rejects foreign response and ignores replies after close', () async {
    repo.branch = 7;
    await cart.load('abc');
    expect(cart.state.server, isNull);
    expect(cart.state.editable, isFalse);
    repo.branch = 3;
    repo.wait = Completer();
    final pending = cart.load('def');
    await cart.close();
    repo.wait!.complete();
    await pending;
    expect(cart.state.server, isNull);
  });
  test(
    'counts use number query, branch day and independent status filters',
    () async {
      final orders = PortalOrdersCubit(3, repo, FlashMessages());
      addTearDown(orders.close);
      expect(
        await orders.counts(const PortalCartsQuery(search: '17', offset: 24)),
        [17, 4],
      );
      expect(repo.queries.first.statuses, isEmpty);
      expect(repo.queries.last.statuses, {PortalCartStatus.returned});
      expect(
        repo.queries.every(
          (q) => q.offset == 0 && q.day == null && q.search == '17',
        ),
        isTrue,
      );
    },
  );

  for (final width in [360.0, 600.0, 900.0, 1200.0, 1366.0]) {
    testWidgets('sent cart is locked at $width', (tester) async {
      useTranslations(const Locale('ar'));
      setScreenSize(tester, Size(width, 760));
      repo.status = PortalCartStatus.sent;
      await cart.load('abc');
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: PortalCartPage(cart: cart, panel: width > 360),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('17'), findsOneWidget);
      expect(find.text(PortalCartKeys.send.ar), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
