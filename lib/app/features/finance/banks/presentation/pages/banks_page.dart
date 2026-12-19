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
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_accounts_list_config.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/banks_list_config.dart';

class BanksPage extends StatefulWidget {
  const BanksPage({
    super.key, this.createBanks, this.createAccounts,
  });
  final BanksListCubit Function()? createBanks;
  final BankAccountsCubit Function(Bank)? createAccounts;

  @override
  State<BanksPage> createState() => _BanksPageState();
}

class _BanksPageState extends State<BanksPage> {
  Bank? _bank;
  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final grants = BankAccess(access);
    final bank = _bank;
    return Scaffold(
      body: SafeArea(
        child: !grants.ready
          ? FormPageTemplate(
              titleKey: BankKeys.banks,
              state: access.state.status == AccessStatus.loading ||
                  access.state.status == AccessStatus.initial
                  ? AppPageState.loading : AppPageState.content,
              child: Column(
                children: [
                  const AppText(ErrorKeys.permission),
                  AppButton(CommonKeys.retry, onPressed: access.retry),
                ],
              ),
            )
          : bank != null && grants.readAccounts
              ? CrudListScreen<
                  BankAccount, BankQuery, BankAccountsCubit, PagedMutationKind
                >(
                  config: bankAccountsListConfig(
                    bank,
                    () => widget.createAccounts?.call(bank) ??
                        sl<BankAccountsCubit>(param1: bank),
                    () => setState(() => _bank = null),
                  ),
                )
              : CrudListScreen<
                  Bank, BankQuery, BanksListCubit, PagedMutationKind
                >(
                  config: banksListConfig(
                    widget.createBanks ?? () => sl<BanksListCubit>(),
                    (selected) => setState(() => _bank = selected),
                  ),
                ),
      ),
    );
  }
}

