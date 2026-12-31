import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/domain/pos_portal_models.dart';
import 'package:accounting_software/app/features/pos/domain/pos_portal_repository.dart';
import 'package:accounting_software/app/features/pos/presentation/localization/pos_floor_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_basket_snapshot.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_controller.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'pos_cashier_test_fixture.dart';

class _Catalog extends Mock implements PosRepository {
  final offsets = <int>[];
  bool unavailable = false;
  bool fail = false;
  @override
  Future<List<PosVariant>> catalog(
    int session,
    int list,
    String query, {
    bool barcode = false,
    bool available = true,
    int? category,
    String? color,
    String? size,
    int offset = 0,
    int? product,
    int? invoiceCurrency,
  }) async {
    expect(
      (session, list, query, barcode, available, product, invoiceCurrency),
      (7, 5, '', false, false, 23, 3),
    );
    offsets.add(offset);
    if (fail) throw const NetworkFailure();
    return [
      for (
        var id = offset + 1;
        id <=
            (offset == 0
                ? 60
                : unavailable
                ? 60
                : 61);
        id++
      )
        PosVariant({
          'product_id': product,
          'variant_id': id,
          'currency_id': invoiceCurrency,
          'unit_price': '12.50',
          'warehouse_id': 9,
          'available': id == 61 ? '0' : '5',
        }),
    ];
  }
}

class _Floor implements PosPortalRepository {
  String? sale;
  int calls = 0;
  bool loseClaim = false;
  bool loseRelease = false;
  PosPortalReason? failure;
  String? reason;
  PosPortalInboxRow get row => PosPortalInboxRow(
    uuid: 'floor',
    orderNo: 7,
    status: sale == null
        ? PosPortalCartStatus.sent
        : PosPortalCartStatus.claimed,
    createdByName: 'staff',
    lineCount: 2,
    pieceCount: Decimal.fromInt(4),
    claimedByMe: sale != null,
    claimedSaleUuid: sale,
  );
  @override
  Future<Either<Failure, PosPortalInbox>> inbox(
    int branchId,
    int sessionId,
    PosPortalInboxQuery query,
  ) async {
    expect((branchId, sessionId), (1, 7));
    return Right((
      items: [row],
      total: 1,
      hasMore: false,
      sentCount: sale == null ? 1 : 0,
    ));
  }

  @override
  Future<Either<Failure, PosPortalClaim>> claim({
    required int sessionId,
    required String uuid,
    required String saleUuid,
    required int priceListId,
  }) async {
    calls++;
    expect((sessionId, uuid, priceListId), (7, 'floor', 5));
    if (failure case final value?) return Left(PosPortalFailure(value));
    if (sale != null) expect(saleUuid, sale);
    sale = saleUuid;
    if (loseClaim) return const Left(NetworkFailure());
    return Right(
      PosPortalClaim(
        uuid: uuid,
        orderNo: 7,
        note: 'fragile',
        items: [
          for (final id in [5, 61])
            PosPortalClaimLine(
              productId: 23,
              variantId: id,
              quantity: Decimal.fromInt(2),
              priceCompare: PosPortalPriceCompare.converted,
              seenUnitPrice: Money.parse('2', 4),
              priceChanged: true,
              availabilityWarning: id == 61,
              otherWarehouseHasStock: true,
            ),
        ],
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> release(int sessionId, String uuid) async {
    sale = null;
    return loseRelease ? const Left(NetworkFailure()) : const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> returnCart(
    int sessionId,
    String uuid,
    String reason,
  ) async {
    this.reason = reason;
    return release(sessionId, uuid);
  }
}

void main() {
  setUpAll(() => registerFallbackValue(const Permission('test')));
  late PosController c;
  late _Floor floor;
  late _Catalog catalog;
  setUp(() {
    catalog = _Catalog();
    floor = _Floor();
    c = cashierController(repository: catalog)..portal = floor;
    c.shift = PosShiftSession({...c.shift!.json, 'status': 'OPEN'});
  });
  Future<bool> open() => c.openFloorOrder(floor.row, (_, _) async => true);
  test(
    'keeps existing tab, paginates once per product and reopens without appending',
    () async {
      final before = c.basket;
      expect(await open(), isTrue);
      expect(catalog.offsets, [0, 60]);
      expect(c.basketTabs.first, same(before));
      expect(c.basket!.uuid, floor.sale);
      expect(c.basket!.lines.last.variant.available, Decimal.zero);
      expect(c.basket!.lines.last.quantity, Decimal.fromInt(2));
      expect(c.floorClaim!.note, 'fragile');
      expect(await open(), isTrue);
      expect(c.basketTabs, hasLength(2));
      expect(c.basket!.lines, hasLength(2));
      expect(await c.relinquishFloorOrder(floor.row, reason: '  '), isFalse);
      expect(floor.reason, isNull);
      expect(
        await c.relinquishFloorOrder(floor.row, reason: ' change '),
        isTrue,
      );
      expect(floor.reason, 'change');
      expect(c.basketTabs.single, same(before));
    },
  );
  test(
    'resumes lost claim by its sale identity and retries only catalog after page failure',
    () async {
      floor.loseClaim = true;
      expect(await open(), isFalse);
      final id = floor.sale;
      floor.loseClaim = false;
      catalog.fail = true;
      expect(await open(), isFalse);
      expect(floor.calls, 2);
      catalog.fail = false;
      expect(await open(), isTrue);
      expect(c.basket!.uuid, id);
      expect(floor.calls, 2);
    },
  );
  test('cannot add an incomplete order or a rejected list', () async {
    floor.failure = PosPortalReason.priceListNotAllowed;
    expect(await open(), isFalse);
    expect(c.notice, PosFloorKeys.listDenied);
    floor.failure = null;
    catalog.unavailable = true;
    final before = c.basket;
    expect(await open(), isFalse);
    expect(c.basket, same(before));
    expect(c.notice, PosFloorKeys.incomplete);
  });
  test(
    'rechecks server ownership before save after a lost release response',
    () async {
      expect(await open(), isTrue);
      floor.loseRelease = true;
      expect(await c.relinquishFloorOrder(floor.row), isFalse);
      await expectLater(c.save(), throwsA(isA<ValidationFailure>()));
      expect(c.basketTabs, hasLength(2));
    },
  );
  test(
    'pending checkout, stale row, session change and a second cashier cannot claim',
    () async {
      final stale = floor.row;
      floor.sale = 'different';
      expect(await c.openFloorOrder(stale, (_, _) async => true), isFalse);
      expect(floor.calls, 0);
      floor.sale = null;
      floor.failure = PosPortalReason.cartAlreadyClaimed;
      expect(await open(), isFalse);
      expect(c.notice, PosFloorKeys.outdated);
      c.basket = c.basket!.change(pending: {});
      expect(await open(), isFalse);
      c.basket = c.basket!.change(clearPending: true);
      floor.failure = PosPortalReason.noOpenSession;
      expect(await open(), isFalse);
      expect(c.floorAllowed, isFalse);
    },
  );
  test('persists sale links in the encrypted basket payload', () {
    final snapshot = PosBasketSnapshot(
      [c.basket!],
      0,
      floorOrders: {'sale': ('floor', 7)},
    );
    expect(
      PosBasketSnapshot.decode(snapshot.encode()).floorOrders,
      snapshot.floorOrders,
    );
  });
}
