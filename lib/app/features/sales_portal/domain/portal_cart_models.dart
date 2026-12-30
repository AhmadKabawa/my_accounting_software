import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/foundation/money/money.dart';

enum PortalCartStatus {
  open,
  sent,
  claimed,
  converted,
  returned,
  cancelled,
  expired,
}

enum PortalCartSort { orderNo, sentAt }

final class PortalCustomer {
  const PortalCustomer({required this.customerId, required this.name, this.phone});
  final int customerId;
  final String name;
  final String? phone;
}

/// `existing` means the phone matched a customer whose name may differ.
typedef PortalQuickCustomer = ({int customerId, bool existing});
typedef PortalCustomerPage = ({List<PortalCustomer> items, bool hasMore});

final class PortalCartLineInput {
  const PortalCartLineInput({
    required this.variantId,
    required this.quantity,
    this.note,
  });
  final int variantId;
  final Decimal quantity;
  final String? note;
}

final class PortalCartDraft {
  const PortalCartDraft({
    required this.uuid,
    required this.items,
    this.customerId,
    this.note,
    this.expectedUpdatedAt,
  });
  final String uuid;
  final List<PortalCartLineInput> items;
  final int? customerId;
  final String? note;

  /// Server version token; pass back exactly as received.
  final String? expectedUpdatedAt;
}

final class PortalCartLine {
  const PortalCartLine({
    required this.variantId,
    required this.productId,
    required this.productName,
    required this.sku,
    required this.quantity,
    this.color,
    this.size,
    this.imageUrl,
    this.seenUnitPrice,
    this.note,
  });
  final int variantId, productId;
  final String productName, sku;
  final String? color, size, imageUrl, note;
  final Decimal quantity;
  final Money? seenUnitPrice;
}

final class PortalCart {
  const PortalCart({
    required this.uuid,
    required this.status,
    required this.branchId,
    required this.items,
    required this.createdByName,
    required this.updatedAt,
    required this.currencyId,
    this.orderNo,
    this.customer,
    this.note,
    this.returnReason,
    this.sentAt,
    this.expiresAt,
    this.priceListId,
    this.approxTotal,
  });
  final String uuid, createdByName, updatedAt;
  final PortalCartStatus status;
  final int branchId, currencyId;
  final int? orderNo, priceListId;
  final PortalCustomer? customer;
  final String? note, returnReason;
  final DateTime? sentAt, expiresAt;
  final Money? approxTotal;
  final List<PortalCartLine> items;
}

enum PortalWarningType { unavailable, insufficient }

typedef PortalCartWarning = ({int variantId, PortalWarningType type});
typedef PortalSendResult = ({PortalCart cart, List<PortalCartWarning> warnings});

final class PortalCartsQuery {
  const PortalCartsQuery({
    this.statuses = const {},
    this.day,
    this.search = '',
    this.sort = PortalCartSort.sentAt,
    this.ascending = false,
    this.limit = 24,
    this.offset = 0,
  });
  final Set<PortalCartStatus> statuses;
  final DateTime? day;

  /// Order number.
  final String search;
  final PortalCartSort sort;
  final bool ascending;
  final int limit, offset;
}

final class PortalCartSummary {
  const PortalCartSummary({
    required this.uuid,
    required this.status,
    required this.lineCount,
    required this.pieceCount,
    required this.currencyId,
    required this.updatedAt,
    this.orderNo,
    this.customerName,
    this.approxTotal,
    this.returnReason,
    this.sentAt,
  });
  final String uuid, updatedAt;
  final PortalCartStatus status;
  final int lineCount, currencyId;
  final Decimal pieceCount;
  final int? orderNo;
  final String? customerName, returnReason;
  final Money? approxTotal;
  final DateTime? sentAt;
}
