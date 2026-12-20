import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/pages/financial_accounts_page.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/routing/financial_accounts_routes.dart';

List<RouteBase> buildFinancialAccountsGoRoutes({
  required AccessCubit accessCubit,
}) => [
  GoRoute(
    path: FinancialAccountsRoutes.accounts.path,
    name: FinancialAccountsRoutes.accounts.name,
    pageBuilder: (_, _) => NoTransitionPage(
      child: BlocProvider.value(
        value: accessCubit,
        child: const FinancialAccountsPage(),
      ),
    ),
  ),
];

