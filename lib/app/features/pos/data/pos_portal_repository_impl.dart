import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';

import '../domain/pos_portal_models.dart';
import '../domain/pos_portal_repository.dart';

typedef _Json = Map<String, dynamic>;

final class PosPortalRepositoryImpl implements PosPortalRepository {
  const PosPortalRepositoryImpl(this.api);
  final IApiClient api;

  Future<Either<Failure, T>> _call<T>(
    String name,
    _Json params,
    T Function(_Json) decode,
  ) async {
    final response = await api.post<T>(
      AppEndpoint('/rest/v1/rpc/${encodePathSegment(name)}'),
      data: params,
      fromJson: decode,
    );
    return response.when<Either<Failure, T>>(
      success: (value) => Right(value),
      failure: (error) {
        if (error is ApiException) {
          if (error.errorCode == 'ERP23') {
            return const Left(
              PosPortalFailure(PosPortalReason.priceListNotAllowed),
            );
          }
          if (error.errorCode == 'ERP22') {
            final key = _key(error.details?.replaceFirst('reason=', ''));
            return Left(
              PosPortalFailure(
                PosPortalReason.values.firstWhere(
                  (r) => r.name.toLowerCase() == key,
                  orElse: () => PosPortalReason.unknown,
                ),
              ),
            );
          }
        }
        return Left(ExceptionMapper.map(error));
      },
    );
  }

  static String? _key(String? v) => v?.replaceAll('_', '').toLowerCase();
  static int _int(Object? v) => int.parse(v.toString());
  static Decimal _decimal(Object? v) => Decimal.parse(v.toString());
  static DateTime? _time(Object? v) =>
      v == null ? null : DateTime.parse(v as String);
  static List<_Json> _rows(Object? v) => (v as List).cast<_Json>();

  @override
  Future<Either<Failure, PosPortalInbox>> inbox(
    int branchId,
    int sessionId,
    PosPortalInboxQuery query,
  ) => _call(
    'portal_cart_inbox',
    {
      'p_branch': branchId,
      'p_session': sessionId,
      'p_query': {
        'q': query.search.trim(),
        'sort': query.sort == PosPortalSort.orderNo ? 'order_no' : 'sent_at',
        'ascending': query.ascending,
        'limit': query.limit,
        'offset': query.offset,
      },
    },
    (j) => (
      items: [for (final r in _rows(j['items'])) _row(r)],
      total: _int(j['total']),
      hasMore: j['has_more'] as bool,
      sentCount: _int(j['sent_count']),
    ),
  );

  static PosPortalInboxRow _row(_Json r) => PosPortalInboxRow(
    uuid: r['uuid'],
    orderNo: _int(r['order_no']),
    status: PosPortalCartStatus.values.byName(
      (r['status'] as String).toLowerCase(),
    ),
    createdByName: r['created_by_name'],
    customerName: r['customer_name'],
    lineCount: _int(r['line_count']),
    pieceCount: _decimal(r['piece_count']),
    sentAt: _time(r['sent_at']),
    expiresAt: _time(r['expires_at']),
    claimedByMe: r['claimed_by_me'],
    claimedSaleUuid: r['claimed_sale_uuid'],
    priceChanged: r['price_changed'],
    availabilityWarning: r['availability_warning'] ?? false,
  );

  @override
  Future<Either<Failure, PosPortalClaim>> claim({
    required int sessionId,
    required String uuid,
    required String saleUuid,
    required int priceListId,
  }) => _call(
    'portal_claim_cart',
    {
      'p_session': sessionId,
      'p_uuid': uuid,
      'p_sale_uuid': saleUuid,
      'p_list': priceListId,
    },
    (j) {
      final cart = j['cart'] as _Json;
      final customer = cart['customer'] as _Json?;
      return PosPortalClaim(
        uuid: cart['uuid'],
        orderNo: _int(cart['order_no']),
        customerId: customer == null ? null : _int(customer['customer_id']),
        customerName: customer?['name'],
        note: cart['note'],
        items: [for (final i in _rows(j['items'])) _line(i)],
      );
    },
  );

  static PosPortalClaimLine _line(_Json i) => PosPortalClaimLine(
    productId: _int(i['product_id']),
    variantId: _int(i['variant_id']),
    quantity: _decimal(i['quantity']),
    seenUnitPrice: i['seen_unit_price'] == null
        ? null
        : Money.fromRaw(
            i['seen_unit_price'].toString(),
            _int(i['seen_currency_id']),
          ),
    priceChanged: i['price_changed'],
    priceCompare: PosPortalPriceCompare.values.firstWhere(
      (c) => c.name.toLowerCase() == _key(i['price_compare']),
    ),
    availabilityWarning: i['availability_warning'],
    otherWarehouseHasStock: i['other_warehouse_has_stock'],
  );

  @override
  Future<Either<Failure, Unit>> release(int sessionId, String uuid) => _call(
    'portal_release_cart',
    {'p_session': sessionId, 'p_uuid': uuid},
    (_) => unit,
  );

  @override
  Future<Either<Failure, Unit>> returnCart(
    int sessionId,
    String uuid,
    String reason,
  ) => _call('portal_return_cart', {
    'p_session': sessionId,
    'p_uuid': uuid,
    'p_reason': reason,
  }, (_) => unit);
}
