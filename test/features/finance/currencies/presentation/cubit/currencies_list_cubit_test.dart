import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/set_currency_active_use_case.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currencies_list_cubit.dart';
import '../../../support/fake_finance_repositories.dart';

void main() {
  test(
    'currency list cubit sends country, status and sort to repository',
    () async {
      final repo = FakeCurrencyRepository();
      final cubit = CurrenciesListCubit(
        getCurrencies: GetCurrenciesUseCase(repo),
        setCurrencyActive: SetCurrencyActiveUseCase(repo),
        flashMessages: FlashMessages(),
      );
      await cubit.load();
      await cubit.setCountryId(44);
      await cubit.setStatus(CurrencyStatusFilter.active);
      await cubit.setSort(CurrencySortField.name, false);
      expect(repo.queries.last.countryId, 44);
      expect(repo.queries.last.status, CurrencyStatusFilter.active);
      expect(repo.queries.last.sortField, CurrencySortField.name);
      expect(repo.queries.last.sortAscending, isFalse);
      await cubit.close();
    },
  );
}
