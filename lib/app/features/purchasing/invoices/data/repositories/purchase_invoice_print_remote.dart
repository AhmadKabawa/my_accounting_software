import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../../domain/purchase_invoice_print_data.dart';
import '../../domain/purchase_invoice_print_repository.dart';

class PurchaseInvoicePrintRemote implements PurchaseInvoicePrintRepository {
  const PurchaseInvoicePrintRemote(this.api);
  final IApiClient api;

  static PurchaseInvoicePrintData parse(Map<String, dynamic> row) {
    final native = row['currency_id'] as int;
    Money amount(Object? raw) => Money.fromRaw(raw, native);
    return PurchaseInvoicePrintData(
      id: row['invoice_id'] as int,
      number: row['invoice_number']?.toString() ?? row['invoice_id'].toString(),
      date: row['invoice_date'] as String,
      supplier: row['supplier'] as String? ?? '',
      native: native, subtotal: amount(row['subtotal']), discount: amount(row['discount']),
      tax: amount(row['tax']), total: amount(row['total_amount']),
      lines: [
        for (final line in row['items'] as List<dynamic>)
          PurchasePrintLine(line['product'].toString(), line['sku'].toString(), line['quantity'].toString(),
            amount(line['unit_cost']), amount(line['total_cost'])),
      ],
      totals: [
        for (final t in row['totals'] as List<dynamic>)
          PurchasePrintTotal(t['currency_id'] as int,
            t['amount'] == null ? null : Money.fromRaw(t['amount'], t['currency_id'] as int),
            t['approximate'] == true, t['rate_at']?.toString()),
      ],
      currencies: {
        for (final cur in row['currencies'] as List<dynamic>)
          cur['id'] as int: CurrencyDisplay(
            currencyId: cur['id'] as int, decimalPlaces: cur['decimal_places'] as int,
            label: cur['code'] as String),
      },
      selectedCurrencies: List<int>.from(row['selected_currency_ids'] as List),
    );
  }

  @override
  Future<Either<Failure, PurchaseInvoicePrintData>> load(int id, List<int> currencyIds) async =>
    (await api.post<PurchaseInvoicePrintData>(
      const AppEndpoint('/rest/v1/rpc/get_purchase_invoice_print_data_fx'),
      data: {'p_invoice': id, 'p_currency_ids': currencyIds}, fromJson: parse,
    )).toEither();
}
