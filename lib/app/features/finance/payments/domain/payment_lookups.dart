import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';

import 'payment_allocation_plan.dart';
import 'payment_voucher.dart';

/// Lookup state belongs to one voucher editor or one list's filter source.
abstract interface class PaymentLookups {
  Map<int, String> get parties;
  Map<int, String> get accounts;
  Map<int, String> get codes;
  Map<int, String> get reasons;
  Set<int> get supplierParties;
  Set<int> get customerParties;
  Map<int, MoneyRounding> get rounding;
  Map<int, String?> get reasonTypes;
  Map<String, String> get policy;
  int get base;

  Future<void> load({bool filters = false});
  Future<int> supplierParty(int id);
  Future<(int?, int?)> lastChoices(String? user, int branch, PaymentVoucherType type);
  Future<void> rememberChoices(
    String? user,
    int branch,
    PaymentVoucherType type, {
    int? cash,
    int? reason,
  });
  Future<Map<int, List<Money>>> balancesForBranch(int branch);
  Future<List<(OpenPaymentDocument, Decimal)>> returns(
    int party,
    int branch,
    bool customer, {
    int? returnId,
    Money? amount,
  });
}
