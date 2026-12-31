import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:equatable/equatable.dart';

import '../../domain/portal_cart_models.dart';
import '../localization/portal_cart_keys.dart';

extension CartLabel on PortalCartStatus {
  PortalCartKeys get label => switch (this) {
    PortalCartStatus.open => PortalCartKeys.open,
    PortalCartStatus.returned => PortalCartKeys.returned,
    PortalCartStatus.sent => PortalCartKeys.sent,
    PortalCartStatus.claimed => PortalCartKeys.claimed,
    PortalCartStatus.converted => PortalCartKeys.converted,
    PortalCartStatus.cancelled => PortalCartKeys.cancelled,
    PortalCartStatus.expired => PortalCartKeys.expired,
  };
}

final class PortalCartState extends Equatable {
  const PortalCartState({
    required this.uuid,
    this.currency,
    this.server,
    this.items = const [],
    this.customer,
    this.note,
    this.dirty = false,
    this.busy = false,
    this.reconcile = false,
    this.error,
    this.warnings = const [],
  });

  factory PortalCartState.saved(
    PortalCart cart, {
    List<PortalCartWarning> warnings = const [],
    bool busy = false,
  }) => PortalCartState(
    uuid: cart.uuid,
    currency: cart.currency,
    server: cart,
    items: cart.items,
    customer: cart.customer,
    note: cart.note,
    warnings: warnings,
    busy: busy,
  );

  final String uuid;
  final CurrencyDisplay? currency;
  final PortalCart? server;
  final List<PortalCartLine> items;
  final PortalCustomer? customer;
  final String? note;
  final List<PortalCartWarning> warnings;
  final bool dirty, busy, reconcile;
  final AppKey? error;

  PortalCartStatus get status => server?.status ?? PortalCartStatus.open;
  bool get editable =>
      !busy &&
      !reconcile &&
      (status == PortalCartStatus.open || status == PortalCartStatus.returned);
  bool get cancellable =>
      !busy &&
      !reconcile &&
      server != null &&
      (editable || status == PortalCartStatus.sent);

  PortalCartState edit({
    List<PortalCartLine>? items,
    PortalCustomer? customer,
    CurrencyDisplay? currency,
    bool clear = false,
    String? note,
  }) => PortalCartState(
    uuid: uuid,
    currency: currency ?? this.currency,
    server: server,
    items: items ?? this.items,
    customer: clear ? null : customer ?? this.customer,
    note: note ?? this.note,
    dirty: true,
  );

  PortalCartState progress({
    bool busy = false,
    AppKey? error,
    bool reconcile = false,
  }) => PortalCartState(
    uuid: uuid,
    currency: currency,
    server: server,
    items: items,
    customer: customer,
    note: note,
    dirty: dirty,
    busy: busy,
    error: error,
    reconcile: reconcile,
    warnings: warnings,
  );

  PortalCartDraft get draft => PortalCartDraft(
    uuid: uuid,
    expectedUpdatedAt: server?.updatedAt,
    customerId: customer?.customerId,
    note: note?.trim().isEmpty == true ? null : note,
    items: [
      for (final item in items)
        PortalCartLineInput(
          variantId: item.variantId,
          quantity: item.quantity,
          note: item.note,
        ),
    ],
  );

  @override
  List<Object?> get props => [
    uuid,
    currency,
    server,
    items,
    customer,
    note,
    dirty,
    busy,
    reconcile,
    error,
    warnings,
  ];
}
