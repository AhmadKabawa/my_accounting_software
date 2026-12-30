import 'dart:math';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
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
  const PortalCustomer({
    required this.customerId,
    required this.name,
    this.phone,
  });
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
  final CurrencyDisplay? currency;
  const PortalCart({
    this.currency,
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
typedef PortalSendResult = ({
  PortalCart cart,
  List<PortalCartWarning> warnings,
});

final class PortalCartsQuery implements PagedQuery<PortalCartsQuery> {
  const PortalCartsQuery({
    this.statuses = const {},
    this.day,
    this.search = '',
    this.sort = PortalCartSort.sentAt,
    this.ascending = false,
    this.limit = 24,
    this.offset = 0,
  }) : assert(limit > 0 && limit <= 60),
       assert(offset >= 0);
  final Set<PortalCartStatus> statuses;
  final DateTime? day;

  /// Order number.
  @override
  final String search;
  final PortalCartSort sort;
  final bool ascending;
  final int limit, offset;
  @override
  int get page => offset ~/ limit + 1;
  @override
  int get pageSize => limit;
  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty || statuses.isNotEmpty || day != null;

  @override
  PortalCartsQuery withSearch(String value) =>
      copyWith(search: value.trim(), offset: 0);
  @override
  PortalCartsQuery withPage(int value) => copyWith(offset: (value - 1) * limit);
  PortalCartsQuery withPageSize(int value) => copyWith(limit: value, offset: 0);
  @override
  PortalCartsQuery cleared() =>
      PortalCartsQuery(limit: limit, sort: sort, ascending: ascending);

  PortalCartsQuery copyWith({
    Set<PortalCartStatus>? statuses,
    DateTime? day,
    bool clearDay = false,
    String? search,
    PortalCartSort? sort,
    bool? ascending,
    int? limit,
    int? offset,
  }) => PortalCartsQuery(
    statuses: statuses ?? this.statuses,
    day: clearDay ? null : day ?? this.day,
    search: search ?? this.search,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    limit: limit ?? this.limit,
    offset: offset ?? this.offset,
  );
}

final class PortalCartSummary {
  final CurrencyDisplay? currency;
  const PortalCartSummary({
    this.currency,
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

/// Allocate once per new draft, including retries after a lost response.
String newPortalCartUuid() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  return [
    for (var i = 0; i < bytes.length; i++) ...[
      if (i == 4 || i == 6 || i == 8 || i == 10) '-',
      bytes[i].toRadixString(16).padLeft(2, '0'),
    ],
  ].join();
}
