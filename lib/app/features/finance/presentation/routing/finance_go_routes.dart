import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/finance/presentation/finance_overview_screen.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balances_page.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/routing/balances_routes.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/routing/finance_master_routes.dart';

List<RouteBase> buildFinanceGoRoutes() => [
  GoRoute(
    path: FinanceRoutes.overview.path,
    name: FinanceRoutes.overview.name,
    builder: (_, _) => const FinanceOverviewScreen(),
  ),
  GoRoute(
    path: BalancesRoutes.balances.path,
    name: BalancesRoutes.balances.name,
    pageBuilder: (_, state) => NoTransitionPage(
      key: state.pageKey,
      child: BalancesPage(access: sl<AccessCubit>()),
    ),
  ),
  GoRoute(
    path: FinanceMasterRoutes.categoriesReasons.path,
    name: FinanceMasterRoutes.categoriesReasons.name,
    builder: (_, state) {
      final kind = state.uri.queryParameters['kind'] == 'payment_reason'
          ? FinanceMasterKind.paymentReason
          : FinanceMasterKind.expenseCategory;
      return BlocProvider.value(
        value: sl<AccessCubit>(),
        child: FinanceMasterPage(
          initialKind: kind,
          initialSearch: state.uri.queryParameters['search'] ?? '',
        ),
      );
    },
  ),
];
