import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';

enum PortalAudience { staff, customer }

/// Server `stock` object. Hidden and level modes never carry a quantity.
sealed class PortalStock {
  const PortalStock();
}

final class PortalExactStock extends PortalStock {
  const PortalExactStock(this.quantity);
  final Decimal quantity;
}

enum PortalStockLevel { available, low, out }

final class PortalLevelStock extends PortalStock {
  const PortalLevelStock(this.level);
  final PortalStockLevel level;
}

final class PortalHiddenStock extends PortalStock {
  const PortalHiddenStock();
}

final class PortalRef {
  const PortalRef({required this.id, required this.name});
  final int id;
  final String name;
}

final class PortalColor {
  const PortalColor({
    required this.productColorId,
    required this.name,
    this.hex,
    this.imageUrls = const [],
  });
  final int productColorId;
  final String name;
  final String? hex;
  final List<String> imageUrls;
}

final class PortalPriceRange {
  final CurrencyDisplay? currency;
  const PortalPriceRange({this.currency, required this.min, required this.max});
  final Money min, max;
}

/// `DETAIL reason=<REASON>` values of `ERP22`.
enum PortalReason {
  productNotFound,
  otherBranchesDisabled,
  queryTooShort,
  settingsUnknownKey,
  settingsInvalidValue,
  settingsChanged,
  cartEmpty,
  cartNotEditable,
  duplicateItem,
  variantNotSellable,
  customerInvalid,
  quantityInvalid,
  cartChanged,
  cartNotSendable,
  cartClaimed,
  cartLocked,
  cartNotCancellable,
  unknown,
}

final class PortalRuleFailure extends Failure {
  const PortalRuleFailure(this.reason)
    : super(messageKey: ErrorKeys.validation);
  final PortalReason reason;

  @override
  List<Object?> get props => [...super.props, reason];
}
