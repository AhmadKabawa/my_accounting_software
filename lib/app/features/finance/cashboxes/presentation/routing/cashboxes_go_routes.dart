import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/pages/cashboxes_page.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/pages/cashbox_currencies_page.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/routing/cashboxes_routes.dart';

List<RouteBase> buildCashboxesGoRoutes({required AccessCubit accessCubit}) => [
  GoRoute(
    path: CashboxesRoutes.cashboxes.path,
    name: CashboxesRoutes.cashboxes.name,
    pageBuilder: (_, _) => NoTransitionPage(
      child: BlocProvider.value(
        value: accessCubit,
        child: const CashboxesPage(),
      ),
    ),
    routes: [
      GoRoute(
    path: ':id/currencies',
    name: CashboxesRoutes.currencies.name,
    pageBuilder: (_, state) => NoTransitionPage(
      key: state.pageKey,
      child: BlocProvider.value(
        value: accessCubit,
        child: CashboxCurrenciesPage(id: int.tryParse(state.pathParameters['id'] ?? '') ?? 0),
      ),
    ),
      ),
    ],
  ),
];


