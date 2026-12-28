import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';

enum DiscountEntry { amount, percent, net }

/// Draft input only. The server validates caps and calculates the tax and total.
extension PosDiscountInput on PosController {
  Decimal discountBase(int? index) => index == null
      ? basket!.estimate.amount + posDecimal(basket!.discount)
      : gross(index: index);

  Decimal? proposedDiscount(String text, DiscountEntry mode, int? index) {
    final n = Decimal.tryParse(posNumber(text.trim()));
    if (n == null || n.sign < 0) return null;
    if (mode == DiscountEntry.percent && n > Decimal.fromInt(100)) return null;
    final raw = switch (mode) {
      DiscountEntry.amount => n,
      DiscountEntry.percent => n * gross(index: index) * Decimal.parse('0.01'),
      DiscountEntry.net => discountBase(index) - n,
    };
    final amount = MoneyRounding(decimalPlaces: 4).apply(raw);
    if (raw.sign < 0 || amount > discountAllowance(index: index)) return null;
    return amount;
  }
}
