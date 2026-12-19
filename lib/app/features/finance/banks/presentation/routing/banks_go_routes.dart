import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/pages/banks_page.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_routes.dart';

List<RouteBase> buildBanksGoRoutes({required AccessCubit accessCubit}) => [
  GoRoute(
    path: BanksRoutes.banks.path,
    name: BanksRoutes.banks.name,
    pageBuilder: (_, _) => NoTransitionPage(
      child: BlocProvider.value(
        value: accessCubit,
        child: const BanksPage(),
      ),
    ),
  ),
];

