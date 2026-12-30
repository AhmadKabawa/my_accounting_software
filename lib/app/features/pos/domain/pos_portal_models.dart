import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';

enum PosPortalCartStatus {
  open,
  sent,
  claimed,
  converted,
  returned,
  cancelled,
  expired,
}

enum PosPortalSort { orderNo, sentAt }

final class PosPortalInboxQuery {
  const PosPortalInboxQuery({
    this.search = '',
    this.sort = PosPortalSort.sentAt,
    this.ascending = true,
    this.limit = 24,
    this.offset = 0,
  });
  final String search;
  final PosPortalSort sort;
  final bool ascending;
  final int limit, offset;
}

final class PosPortalInboxRow {
  const PosPortalInboxRow({
    required this.uuid,
    required this.orderNo,
    required this.status,
    required this.createdByName,
    required this.lineCount,
    required this.pieceCount,
    required this.claimedByMe,
    this.customerName,
    this.sentAt,
    this.expiresAt,
    this.priceChanged,
    this.availabilityWarning = false,
    this.claimedSaleUuid,
  });
  final String uuid, createdByName;
  final int orderNo, lineCount;
  final PosPortalCartStatus status;
  final Decimal pieceCount;
  final bool claimedByMe, availabilityWarning;
  final String? customerName, claimedSaleUuid;
  final DateTime? sentAt, expiresAt;

  /// Null means "not verified".
  final bool? priceChanged;
}

typedef PosPortalInbox = ({
  List<PosPortalInboxRow> items,
  int total,
  bool hasMore,
  int sentCount,
});

enum PosPortalPriceCompare { sameCurrency, converted, noRate, noPrice }

final class PosPortalClaimLine {
  const PosPortalClaimLine({
    required this.productId,
    required this.variantId,
    required this.quantity,
    required this.priceCompare,
    required this.availabilityWarning,
    required this.otherWarehouseHasStock,
    this.seenUnitPrice,
    this.priceChanged,
  });
  final int productId, variantId;
  final Decimal quantity;
  final Money? seenUnitPrice;
  final bool? priceChanged;
  final PosPortalPriceCompare priceCompare;
  final bool availabilityWarning, otherWarehouseHasStock;
}

final class PosPortalClaim {
  const PosPortalClaim({
    required this.uuid,
    required this.orderNo,
    required this.items,
    this.customerId,
    this.customerName,
    this.note,
  });
  final String uuid;
  final int orderNo;
  final int? customerId;
  final String? customerName, note;
  final List<PosPortalClaimLine> items;
}

enum PosPortalReason {
  noOpenSession,
  cartNotFound,
  cartAlreadyClaimed,
  cartNotClaimable,
  cartExpired,
  saleUuidInUse,
  branchMismatch,
  cartNotClaimedByYou,
  reasonRequired,
  priceListNotAllowed,
  unknown,
}

final class PosPortalFailure extends Failure {
  const PosPortalFailure(this.reason) : super(messageKey: ErrorKeys.validation);
  final PosPortalReason reason;

  @override
  List<Object?> get props => [...super.props, reason];
}
