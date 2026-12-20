import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_access.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_accounts_list_config.dart';

import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

class FinancialAccountsPage extends StatelessWidget {
  const FinancialAccountsPage({super.key, this.createCubit});
  final FinancialAccountsCubit Function()? createCubit;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    return FinancialAccountAccess(access).read
        ? CrudListScreen<
            FinancialAccountRow, FinancialAccountQuery,
            FinancialAccountsCubit, PagedMutationKind
          >(
            config: financialAccountsListConfig(
              createCubit ?? () => sl<FinancialAccountsCubit>(),
            ),
          )
        : FinanceAccessPage(titleKey: FinancialAccountKeys.accounts, access: access);
  }
}
