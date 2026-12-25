import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

class PurchasePrintLine {
  const PurchasePrintLine(this.name, this.sku, this.quantity, this.unitCost, this.total);
  final String name, sku, quantity;
  final Money unitCost, total;
}
class PurchasePrintTotal {
  const PurchasePrintTotal(this.currencyId, this.money, this.approximate, this.rateAt);
  final int currencyId;
  final Money? money;
  final bool approximate;
  final String? rateAt;
}
class PurchaseInvoicePrintData {
  const PurchaseInvoicePrintData({
    required this.id, required this.number, required this.date, required this.supplier,
    required this.native, required this.subtotal, required this.discount, required this.tax,
    required this.total, required this.lines, required this.totals, required this.currencies,
    required this.selectedCurrencies,
  });
  final int id, native;
  final String number, date, supplier;
  final Money subtotal, discount, tax, total;
  final List<PurchasePrintLine> lines;
  final List<PurchasePrintTotal> totals;
  final Map<int, CurrencyDisplay> currencies;
  final List<int> selectedCurrencies;
}
