import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_draft.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/failures/exchange_rate_failure_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/create_exchange_rate_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rate_form_cubit.dart';
import '../../../support/fake_finance_repositories.dart';

void main() {
  test('duplicate pair/date failure is returned on rate date', () async {
    final repo = FakeExchangeRatesRepository();
    final cubit = ExchangeRateFormCubit(
      createRate: CreateExchangeRateUseCase(repo),
      flashMessages: FlashMessages(),
    );
    final effects = <ExchangeRateFormEffect>[];
    final sub = cubit.effectStream.listen(effects.add);
    await cubit.save(
      const ExchangeRateDraft(
        fromCurrencyId: 1,
        toCurrencyId: 2,
        rate: '1.2345',
        rateDate: '2026-12-10T00:00:00Z',
        source: 'manual',
        note: 'manual note',
        isApproved: false,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(effects.single, isA<ExchangeRateSaveFailedEffect>());
    expect(
      (effects.single as ExchangeRateSaveFailedEffect).fieldErrors['rate_date'],
      ExchangeRateFailureKeys.duplicate,
    );
    expect(cubit.state, ExchangeRateFormStatus.idle);
    await sub.cancel();
    await cubit.close();
  });
}
