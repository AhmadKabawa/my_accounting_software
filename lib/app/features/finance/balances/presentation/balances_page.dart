import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_scope.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balance_keys.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balances_cubit.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balances_list_config.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

class BalancesPage extends StatelessWidget {
  const BalancesPage({super.key, required this.access, this.createCubit});
  final AccessCubit access;
  final BalancesCubit Function()? createCubit;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      final scope = BalanceScope(state.isReady ? state.snapshot : null);
      if (!scope.canRead) return FinanceAccessPage(titleKey: BalanceKeys.title, access: access);
      if (!scope.verifiedUnrestricted) {
        return const FinanceStatusPage(titleKey: BalanceKeys.title,
          messageKey: BalanceKeys.scopePending,
          breadcrumb: FinanceBreadcrumb(section: BalanceKeys.title));
      }
      return BlocProvider.value(
        value: access,
        child: CrudListScreen<BalanceRow, BalanceQuery, BalancesCubit, PagedMutationKind>(
          key: ValueKey(state.snapshot),
          config: balancesListConfig(createCubit ?? () => sl<BalancesCubit>()),
        ),
      );
    },
  );
}
