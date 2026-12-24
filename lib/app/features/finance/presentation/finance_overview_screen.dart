import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/presentation/localization/finance_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_routes.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/routing/cashboxes_routes.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/routing/financial_accounts_routes.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/routing/finance_master_routes.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balance_keys.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/routing/balances_routes.dart';

class FinanceOverviewScreen extends StatelessWidget {
  const FinanceOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) => AppModuleOverviewTemplate(
    titleKey: NavKeys.finance,
    subtitle: const AppText(FinanceKeys.overviewSubtitle),
    searchLabelKey: FinanceKeys.overviewSearch,
    searchHintKey: FinanceKeys.overviewSearchHint,
    noResultsKey: FinanceKeys.overviewNoResults,
    sections: [
      AppModuleOverviewSection(
        titleKey: FinanceKeys.group,
        entries: [
          AppModuleOverviewEntry(
            icon: AppIcons.payment,
            titleKey: FinancialAccountKeys.accounts,
            descriptionKey: FinanceKeys.accountsDescription,
            onOpen: () => context.go(FinancialAccountsRoutes.accounts.path),
          ),
          AppModuleOverviewEntry(
            icon: AppIcons.cash,
            titleKey: CashboxKeys.cashboxes,
            descriptionKey: FinanceKeys.cashboxesDescription,
            onOpen: () => context.go(CashboxesRoutes.cashboxes.path),
          ),
          AppModuleOverviewEntry(
            icon: AppIcons.cash,
            titleKey: BankKeys.banks,
            descriptionKey: FinanceKeys.banksDescription,
            onOpen: () => context.go(BanksRoutes.banks.path),
          ),
          AppModuleOverviewEntry(
            icon: AppIcons.attributes,
            titleKey: FinanceMasterKeys.title,
            descriptionKey: FinanceKeys.categoriesDescription,
            onOpen: () => context.go(FinanceMasterRoutes.categoriesReasons.path),
          ),
          AppModuleOverviewEntry(
            icon: AppIcons.payment,
            titleKey: BalanceKeys.title,
            descriptionKey: FinanceKeys.balancesDescription,
            onOpen: () => context.go(BalancesRoutes.balances.path),
          ),
        ],
      ),
    ],
  );
}
