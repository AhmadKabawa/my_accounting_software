import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart' show AppButton;
import 'package:accounting_software/app/features/finance/insights/presentation/localization/insight_keys.dart';
import 'package:accounting_software/app/features/finance/cash_counts/presentation/cash_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_access.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:accounting_software/app/features/accounting/presentation/routing/accounting_routes.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/domain/adjustment_access.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/presentation/adjustment_keys.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart';
import 'package:accounting_software/app/core/access/permissions.dart'
    show Permissions;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/presentation/finance_permissions.dart';
import 'package:accounting_software/app/features/finance/presentation/localization/finance_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_routes.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/routing/currencies_routes.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_routes.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/routing/cashboxes_routes.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/routing/financial_accounts_routes.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/routing/finance_master_routes.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_keys.dart';
import 'package:accounting_software/app/features/finance/deferred_expenses/presentation/deferred_expense_page.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balance_keys.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/routing/balances_routes.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';

import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_keys.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_page.dart';

import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_keys.dart';
import 'package:accounting_software/app/features/finance/payroll/presentation/payroll_page.dart';

import 'package:accounting_software/app/features/finance/expenses/domain/expense_access.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';

import 'package:accounting_software/app/features/finance/expenses/domain/expense_review.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_keys.dart';

import 'package:accounting_software/app/features/finance/opening_balances/presentation/opening_access.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/localization/opening_keys.dart';

class FinanceOverviewScreen extends StatelessWidget {
  const FinanceOverviewScreen({super.key, this.backToReport});

  final VoidCallback? backToReport;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final canReadFinancialAccounts = access.can(
      FinancePermissions.financialRead,
    );
    final canReadBalances = access.can(BalanceScope.readPermission);

    return AppModuleOverviewTemplate(
      titleKey: NavKeys.finance,
      subtitle: backToReport == null
          ? const AppText(FinanceKeys.overviewSubtitle)
          : AppButton(InsightKeys.full, onPressed: backToReport),
      searchLabelKey: FinanceKeys.overviewSearch,
      searchHintKey: FinanceKeys.overviewSearchHint,
      noResultsKey: FinanceKeys.overviewNoResults,
      sections: [
        AppModuleOverviewSection(
          titleKey: FinanceKeys.group,
          entries: [
            if (canReadFinancialAccounts)
              AppModuleOverviewEntry(
                icon: AppIcons.payment,
                titleKey: FinancialAccountKeys.accounts,
                descriptionKey: FinanceKeys.accountsDescription,
                onOpen: () => context.go(FinancialAccountsRoutes.accounts.path),
              ),
            if (canReadFinancialAccounts)
              AppModuleOverviewEntry(
                icon: AppIcons.cash,
                titleKey: CashboxKeys.cashboxes,
                descriptionKey: FinanceKeys.cashboxesDescription,
                onOpen: () => context.go(CashboxesRoutes.cashboxes.path),
              ),
            if (BankAccess(access).canListBanks)
              AppModuleOverviewEntry(
                icon: AppIcons.banks,
                titleKey: BankKeys.banks,
                descriptionKey: FinanceKeys.banksDescription,
                onOpen: () => context.go(BanksRoutes.banks.path),
              ),
            AppModuleOverviewEntry(
              icon: AppIcons.currencies,
              titleKey: CurrenciesKeys.title,
              descriptionKey: FinanceKeys.currenciesDescription,
              onOpen: () => context.go(CurrenciesRoutes.currencies.path),
            ),
            AppModuleOverviewEntry(
              icon: AppIcons.exchangeRates,
              titleKey: ExchangeRatesKeys.title,
              descriptionKey: FinanceKeys.exchangeRatesDescription,
              onOpen: () => context.go(ExchangeRatesRoutes.exchangeRates.path),
            ),
          ],
        ),
        AppModuleOverviewSection(
          titleKey: FinanceKeys.groupAccounting,
          entries: [
            if (access.can(TransferAccess.read))
              AppModuleOverviewEntry(
                icon: AppIcons.stockTransfers,
                titleKey: MoneyTransferKeys.title,
                descriptionKey: MoneyTransferKeys.description,
                onOpen: () => context.go(FinanceRoutes.transfers.path),
              ),
            if (PartiesRoutes.canReadOwners(access))
              AppModuleOverviewEntry(
                icon: AppIcons.customers,
                titleKey: PartiesRoutes.ownerLabel,
                descriptionKey: PartiesRoutes.ownerDescription,
                onOpen: () => context.go(PartiesRoutes.owners.path),
              ),
            if (access.can(Permissions.finance.payments))
              AppModuleOverviewEntry(
                icon: AppIcons.payment,
                titleKey: PaymentVoucherKeys.title,
                descriptionKey: PaymentVoucherKeys.description,
                onOpen: () => context.go(FinanceRoutes.payments.path),
              ),
            if (access.can(PayrollPage.read))
              AppModuleOverviewEntry(
                icon: AppIcons.payment,
                titleKey: PayrollKeys.title,
                descriptionKey: PayrollKeys.description,
                onOpen: () => context.go(FinanceRoutes.payroll.path),
              ),
            if (access.can(RevaluationPage.read))
              AppModuleOverviewEntry(
                icon: AppIcons.attributes,
                titleKey: RevaluationKeys.title,
                descriptionKey: RevaluationKeys.description,
                onOpen: () => context.go(FinanceRoutes.revaluation.path),
              ),
            if (access.can(ExpenseAccess.read))
              AppModuleOverviewEntry(
                icon: AppIcons.payment,
                titleKey: ExpenseKeys.title,
                descriptionKey: ExpenseKeys.description,
                onOpen: () => context.go(FinanceRoutes.expenses.path),
              ),
            if (access.can(ExpenseReviewAccess.read))
              AppModuleOverviewEntry(
                icon: AppIcons.checklist,
                titleKey: ExpenseReviewKeys.title,
                descriptionKey: ExpenseReviewKeys.description,
                onOpen: () => context.go(FinanceRoutes.expenseReview.path),
              ),
            if (access.can(DeferredExpensePage.read))
              AppModuleOverviewEntry(
                icon: AppIcons.payment,
                titleKey: DeferredExpenseKeys.title,
                descriptionKey: DeferredExpenseKeys.description,
                onOpen: () => context.go(FinanceRoutes.deferredExpenses.path),
              ),
            AppModuleOverviewEntry(
              icon: AppIcons.attributes,
              titleKey: FinanceMasterKeys.title,
              descriptionKey: FinanceKeys.categoriesDescription,
              onOpen: () =>
                  context.go(FinanceMasterRoutes.categoriesReasons.path),
            ),
          ],
        ),
        if (access.can(AccountingRoutes.read) ||
            access.can(AccountingRoutes.journalRead))
          AppModuleOverviewSection(
            titleKey: AccountingRoutes.title,
            entries: [
              if (access.can(AccountingRoutes.read))
                AppModuleOverviewEntry(
                  icon: AppIcons.attributes,
                  titleKey: AccountingRoutes.chartTitle,
                  descriptionKey: AccountingRoutes.chartDescription,
                  onOpen: () => context.go(AccountingRoutes.chart.path),
                ),
              if (access.can(AccountingRoutes.read))
                AppModuleOverviewEntry(
                  icon: AppIcons.checklist,
                  titleKey: AccountingRoutes.mappingTitle,
                  descriptionKey: AccountingRoutes.mappingDescription,
                  onOpen: () => context.go(AccountingRoutes.mapping.path),
                ),
              if (access.can(AccountingRoutes.journalRead))
                AppModuleOverviewEntry(
                  icon: AppIcons.checklist,
                  titleKey: AccountingRoutes.journalTitle,
                  descriptionKey: AccountingRoutes.journalDescription,
                  onOpen: () => context.go(AccountingRoutes.journal.path),
                ),
              if (access.can(AccountingRoutes.periodRead))
                AppModuleOverviewEntry(
                  icon: AppIcons.attributes,
                  titleKey: AccountingRoutes.periodsTitle,
                  descriptionKey: AccountingRoutes.periodsDescription,
                  onOpen: () => context.go(AccountingRoutes.periods.path),
                ),
            ],
          ),
        if (canReadBalances ||
            access.can(Permissions.reconcile.cash) ||
            access.can(AdjustmentAccess.read) ||
            access.can(OpeningScope.route))
          AppModuleOverviewSection(
            titleKey: FinanceKeys.groupBalances,
            entries: [
              if (access.can(Permissions.reconcile.cash))
                AppModuleOverviewEntry(
                  icon: AppIcons.cash,
                  titleKey: CashCountKeys.title,
                  descriptionKey: CashCountKeys.description,
                  onOpen: () => context.go(FinanceRoutes.cashCounts.path),
                ),
              if (access.can(OpeningScope.route))
                AppModuleOverviewEntry(
                  icon: AppIcons.checklist,
                  titleKey: OpeningKeys.title,
                  descriptionKey: OpeningKeys.description,
                  onOpen: () => context.go(FinanceRoutes.openingBalances.path),
                ),
              if (canReadBalances)
                AppModuleOverviewEntry(
                  icon: AppIcons.payment,
                  titleKey: BalanceKeys.title,
                  descriptionKey: FinanceKeys.balancesDescription,
                  onOpen: () => context.go(BalancesRoutes.balances.path),
                ),
              if (access.can(AdjustmentAccess.read))
                AppModuleOverviewEntry(
                  icon: AppIcons.payment,
                  titleKey: AdjustmentKeys.title,
                  descriptionKey: AdjustmentKeys.nativeOnly,
                  onOpen: () =>
                      context.go(FinanceRoutes.balanceAdjustments.path),
                ),
            ],
          ),
      ],
    );
  }
}
