import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';

import '../domain/portal_cart_models.dart';
import '../domain/portal_cart_repository.dart';
import '../domain/portal_common.dart';
import 'portal_catalog_mapper.dart';
import 'portal_rpc.dart';

final class PortalCartRepositoryImpl implements PortalCartRepository {
  const PortalCartRepositoryImpl(this.rpc);
  final PortalRpc rpc;

  @override
  Future<Either<Failure, PortalCustomerPage>> searchCustomers(
    int branchId,
    String query, {
    int offset = 0,
  }) => rpc(
    'portal_customer_search',
    {'p_branch': branchId, 'p_query': query.trim(), 'p_offset': offset},
    (j) => (
      items: [for (final c in portalRows(j['items'])) _customer(c)!],
      hasMore: j['has_more'] as bool,
    ),
  );

  @override
  Future<Either<Failure, PortalQuickCustomer>> quickAddCustomer({
    required String name,
    required String phone,
  }) => rpc(
    'quick_add_customer',
    {'p_name': name, 'p_phone': phone},
    (j) => (
      customerId: portalInt(j['customer_id']),
      existing: j['existing'] as bool,
    ),
  );

  @override
  Future<Either<Failure, PortalCart>> saveCart(
    int branchId,
    PortalCartDraft draft,
  ) => rpc('portal_save_cart', {
    'p_branch': branchId,
    'p_uuid': draft.uuid,
    'p_header': {'customer_id': draft.customerId, 'note': draft.note},
    'p_items': [
      for (final i in draft.items)
        {
          'variant_id': i.variantId,
          'quantity': i.quantity.toString(),
          'note': i.note,
        },
    ],
    'p_expected_updated_at': draft.expectedUpdatedAt,
  }, _cart);

  @override
  Future<Either<Failure, PortalSendResult>> sendCart(String uuid) => rpc(
    'portal_send_cart',
    {'p_uuid': uuid},
    (j) => (
      cart: _cart(j['cart'] as PortalJson),
      warnings: [
        for (final w in portalRows(j['warnings']))
          (
            variantId: portalInt(w['variant_id']),
            type: PortalWarningType.values.byName(
              (w['type'] as String).toLowerCase(),
            ),
          ),
      ],
    ),
  );

  @override
  Future<Either<Failure, PortalCart>> cancelCart(
    String uuid, {
    String? reason,
  }) => rpc('portal_cancel_cart', {'p_uuid': uuid, 'p_reason': reason}, _cart);

  @override
  Future<Either<Failure, PaginatedResult<PortalCartSummary>>> myCarts(
    int branchId,
    PortalCartsQuery query,
  ) => rpc('portal_my_carts', {
    'p_branch': branchId,
    'p_query': {
      'q': query.search.trim(),
      'status': [for (final s in query.statuses) s.name.toUpperCase()],
      if (query.day != null)
        'day': query.day!.toIso8601String().substring(0, 10),
      'sort': query.sort == PortalCartSort.orderNo ? 'order_no' : 'sent_at',
      'ascending': query.ascending,
      'limit': query.limit,
      'offset': query.offset,
    },
  }, (j) => portalPage(j, query.page, query.pageSize, _summary));

  @override
  Future<Either<Failure, PortalCart>> cart(int branchId, String uuid) async {
    final result = await rpc('portal_my_carts', {
      'p_branch': branchId,
      'p_query': {'uuid': uuid, 'include_items': true},
    }, (j) => portalRows(j['items']).map(_cart).toList());
    return result.fold<Either<Failure, PortalCart>>(
      (failure) => Left(failure),
      (carts) => carts.isEmpty
          ? const Left(PortalRuleFailure(PortalReason.unknown))
          : Right(carts.first),
    );
  }

  static PortalCustomer? _customer(PortalJson? j) => j == null
      ? null
      : PortalCustomer(
          customerId: portalInt(j['customer_id']),
          name: j['name'],
          phone: j['phone'],
        );

  static PortalCartStatus _status(Object? v) =>
      PortalCartStatus.values.byName(v.toString().toLowerCase());

  static DateTime? _time(Object? v) =>
      v == null ? null : DateTime.parse(v as String);

  static Money? _money(Object? v, int currencyId) =>
      v == null ? null : Money.fromRaw(v.toString(), currencyId);

  static PortalCart _cart(PortalJson j) {
    final currencyId = portalInt(j['currency_id']);
    return PortalCart(
      uuid: j['uuid'],
      status: _status(j['status']),
      branchId: portalInt(j['branch_id']),
      orderNo: optionalInt(j['order_no']),
      customer: _customer(j['customer'] as PortalJson?),
      note: j['note'],
      returnReason: j['return_reason'],
      createdByName: j['created_by_name'],
      sentAt: _time(j['sent_at']),
      expiresAt: _time(j['expires_at']),
      updatedAt: j['updated_at'],
      currencyId: currencyId,
      currency: portalCurrency(j['currency'] as PortalJson?),
      priceListId: optionalInt(j['price_list_id']),
      approxTotal: _money(j['approx_total'], currencyId),
      items: [
        for (final i in portalRows(j['items']))
          PortalCartLine(
            variantId: portalInt(i['variant_id']),
            productId: portalInt(i['product_id']),
            productName: i['product_name'],
            sku: i['sku'],
            color: i['color'],
            size: i['size'],
            imageUrl: i['image_url'],
            quantity: Decimal.parse(i['quantity'].toString()),
            seenUnitPrice: _money(i['seen_unit_price'], currencyId),
            note: i['note'],
          ),
      ],
    );
  }

  static PortalCartSummary _summary(PortalJson j) {
    final currencyId = portalInt(j['currency_id']);
    return PortalCartSummary(
      uuid: j['uuid'],
      status: _status(j['status']),
      orderNo: optionalInt(j['order_no']),
      customerName: j['customer_name'],
      lineCount: portalInt(j['line_count']),
      pieceCount: Decimal.parse(j['piece_count'].toString()),
      approxTotal: _money(j['approx_total'], currencyId),
      currencyId: currencyId,
      currency: portalCurrency(j['currency'] as PortalJson?),
      returnReason: j['return_reason'],
      sentAt: _time(j['sent_at']),
      updatedAt: j['updated_at'],
    );
  }
}
