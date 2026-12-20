import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_access.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_accounts_list_config.dart';

class FinancialAccountsPage extends StatelessWidget {
  const FinancialAccountsPage({super.key, this.createCubit});
  final FinancialAccountsCubit Function()? createCubit;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    return Scaffold(
      body: SafeArea(
        child: FinancialAccountAccess(access).read
            ? CrudListScreen<
                FinancialAccountRow, FinancialAccountQuery,
                FinancialAccountsCubit, PagedMutationKind
              >(
                config: financialAccountsListConfig(
                  createCubit ?? () => sl<FinancialAccountsCubit>(),
                ),
              )
            : FormPageTemplate(
                titleKey: FinancialAccountKeys.accounts,
                state: access.state.status == AccessStatus.initial ||
                    access.state.status == AccessStatus.loading
                    ? AppPageState.loading : AppPageState.content,
                child: Column(
                  children: [
                    const AppText(ErrorKeys.permission),
                    AppButton(CommonKeys.retry, onPressed: access.retry),
                  ],
                ),
              ),
      ),
    );
  }
}

