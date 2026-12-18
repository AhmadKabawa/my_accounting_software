import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/get_exchange_rates_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/usecase/set_exchange_rate_approval_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rates_list_cubit.dart';
import '../../../support/fake_finance_repositories.dart';

void main() {
  test(
    'exchange-rate list cubit sends pair, source, approval, dates and sort to repository',
    () async {
      final repo = FakeExchangeRatesRepository();
      final cubit = ExchangeRatesListCubit(
        getRates: GetExchangeRatesUseCase(repo),
        setApproval: SetExchangeRateApprovalUseCase(repo),
        flashMessages: FlashMessages(),
      );
      final from = DateTime(2026, 1, 1), to = DateTime(2026, 1, 31);
      await cubit.load();
      await cubit.setFrom(1);
      await cubit.setTo(2);
      await cubit.setSource(ExchangeRateSourceFilter.bank);
      await cubit.setApproval(ExchangeRateApprovalFilter.approved);
      await cubit.setDateFrom(from);
      await cubit.setDateTo(to);
      await cubit.setSort(ExchangeRateSortField.rate, true);
      final q = repo.queries.last;
      expect(q.fromCurrencyId, 1);
      expect(q.toCurrencyId, 2);
      expect(q.source, ExchangeRateSourceFilter.bank);
      expect(q.approval, ExchangeRateApprovalFilter.approved);
      expect(q.dateFrom, from);
      expect(q.dateTo, to);
      expect(q.sortField, ExchangeRateSortField.rate);
      expect(q.sortAscending, isTrue);
      await cubit.close();
    },
  );
}
