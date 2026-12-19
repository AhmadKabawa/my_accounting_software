import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/routing/currencies_go_routes.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_go_routes.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/routing/finance_master_routes.dart';

List<RouteBase> buildFinanceGoRoutes() => [
  ...buildCurrenciesGoRoutes(),
  ...buildExchangeRatesGoRoutes(),
  GoRoute(
    path: FinanceMasterRoutes.categoriesReasons.path,
    name: FinanceMasterRoutes.categoriesReasons.name,
    builder: (_, _) => BlocProvider.value(
      value: sl<AccessCubit>(),
      child: const FinanceMasterPage(),
    ),
  ),
];
