import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/failures/currency_failure_keys.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/create_currency_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/update_currency_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currency_form_cubit.dart';
import '../../../support/fake_finance_repositories.dart';

void main() {
  test('duplicate code failure is returned on the code field', () async {
    final repo = FakeCurrencyRepository();
    final cubit = CurrencyFormCubit(
      createCurrency: CreateCurrencyUseCase(repo),
      updateCurrency: UpdateCurrencyUseCase(repo),
      flashMessages: FlashMessages(),
    );
    final effects = <CurrencyFormEffect>[];
    final sub = cubit.effectStream.listen(effects.add);
    await cubit.save(
      draft: const CurrencyDraft(
        code: 'USD',
        name: 'US Dollar',
        decimalPlaces: 2,
        roundingIncrement: '0',
        roundingMethod: 'HALF_UP',
        isActive: true,
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(effects.single, isA<CurrencySaveFailedEffect>());
    expect(
      (effects.single as CurrencySaveFailedEffect).fieldErrors['code'],
      CurrencyFailureKeys.duplicateCode,
    );
    expect(cubit.state, CurrencyFormStatus.idle);
    await sub.cancel();
    await cubit.close();
  });
}
