import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/presentation/localization/finance_keys.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/routing/currencies_routes.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_routes.dart';

class FinanceOverviewScreen extends StatelessWidget {
  const FinanceOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) => AppModuleOverviewTemplate(
    titleKey: FinanceKeys.title,
    subtitle: const AppText(FinanceKeys.overviewSubtitle),
    searchLabelKey: FinanceKeys.overviewSearch,
    searchHintKey: FinanceKeys.overviewSearchHint,
    noResultsKey: FinanceKeys.overviewNoResults,
    sections: [
      AppModuleOverviewSection(
        titleKey: FinanceKeys.group,
        entries: [
          AppModuleOverviewEntry(
            icon: AppIcons.cash,
            titleKey: CurrenciesKeys.title,
            descriptionKey: FinanceKeys.currenciesDescription,
            onOpen: () => context.go(CurrenciesRoutes.currencies.path),
          ),
          AppModuleOverviewEntry(
            icon: AppIcons.trendUp,
            titleKey: ExchangeRatesKeys.title,
            descriptionKey: FinanceKeys.exchangeRatesDescription,
            onOpen: () => context.go(ExchangeRatesRoutes.exchangeRates.path),
          ),
        ],
      ),
    ],
  );
}
