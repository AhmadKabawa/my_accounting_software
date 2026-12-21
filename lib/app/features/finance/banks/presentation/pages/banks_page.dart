import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/banks_list_config.dart';

import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_routes.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

class BanksPage extends StatelessWidget {
  const BanksPage({super.key, this.createBanks});
  final BanksListCubit Function()? createBanks;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final grants = BankAccess(access);
    if (!(grants.ready && (grants.readAccounts || grants.manageBanks))) {
      return FinanceAccessPage(titleKey: BankKeys.banks, access: access);
    }
    return CrudListScreen<Bank, BankQuery, BanksListCubit, PagedMutationKind>(
      config: banksListConfig(
        createBanks ?? () => sl<BanksListCubit>(),
        (row) {
          if (grants.readAccounts) {
            context.goNamed(BanksRoutes.accounts.name,
              pathParameters: {'id': row.id.toString()});
          }
        },
      ),
    );
  }
}
