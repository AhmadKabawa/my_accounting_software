import 'package:accounting_software/app/features/finance/payments/di/payment_vouchers_di.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/currencies/di/currencies_di.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/di/exchange_rates_di.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/features/finance/expenses/di/expenses_di.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';

class _ApiClient extends Mock implements IApiClient {}

class _AccessCubit extends Mock implements AccessCubit {}

void main() {
  setUp(() async {
    await sl.reset();
    sl.registerSingleton<IApiClient>(_ApiClient());
    sl.registerSingleton<AccessCubit>(_AccessCubit());
  });

  tearDown(() => sl.reset());
  test('payment repository is registered lazily', () {
    initPaymentVouchersDI();
    expect(
      sl<PaymentVouchersRepository>(),
      same(sl<PaymentVouchersRepository>()),
    );
  });

  test('expenses repository uses the shared API client', () {
    initExpensesDI();
    expect(sl<ExpensesRepository>().api, same(sl<IApiClient>()));
  });

  test(
    'currency and exchange rate DI share one currency options factory',
    () async {
      initCurrenciesDI();
      initExchangeRatesDI();

      final first = sl<CurrencyOptionsCubit>();
      final second = sl<CurrencyOptionsCubit>();
      expect(first, isNot(same(second)));
      await first.close();
      await second.close();
    },
  );
}
