import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';

Future<AppMoneyBatchAmounts> loadMoneyDisplayBatch(
  List<Money> amounts,
  List<int> targets,
  AppMoneyBatchKind kind,
  int? branchId,
) async {
  final response = await sl<IApiClient>().post(
    const AppEndpoint('/rest/v1/rpc/get_fx_display_amounts'),
    data: {
      'p_amounts': [
        for (final amount in amounts)
          {'currency_id': amount.currencyId, 'amount': amount.toPlainString()},
      ],
      'p_targets': targets,
      'p_kind': kind.name.toUpperCase(),
      'p_branch_id': branchId,
    },
    fromJson: _mapAmounts,
  );
  return response.when(success: (value) => value, failure: (_) => const {});
}

AppMoneyBatchAmounts _mapAmounts(Map<String, dynamic> response) {
  final result = <Money, Map<int, AppMoneySecondary>>{};
  for (final row in response['amounts'] as List) {
    final source = Money.fromRaw(
      row['source_amount'],
      row['source_currency_id'] as int,
    );
    final currencyId = row['currency_id'] as int;
    final converted = Money.fromRaw(row['amount'], currencyId);
    final currency = CurrencyDisplay(
      currencyId: currencyId,
      decimalPlaces: row['decimal_places'] as int,
      label: row['code'] as String,
      roundingMethod: MoneyRoundingMethod.fromCode(
        row['rounding_method'] as String,
      ),
    );
    result.putIfAbsent(source, () => {})[currencyId] = AppMoneySecondary(
      money: converted,
      currency: currency,
    );
  }
  return result;
}
