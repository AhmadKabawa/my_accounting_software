import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/routing/currencies_routes.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_routes.dart';

import 'package:accounting_software/app/features/org/employees/domain/employee_access.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employee_keys.dart';
import 'package:accounting_software/app/features/org/pos_terminals/presentation/localization/org_pos_keys.dart';

class OrganizationOverviewScreen extends StatelessWidget {
  const OrganizationOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final canListBranches = OrgAccess(
      context.watch<AccessCubit>(),
    ).canListBranches;

    final canReadEmployees = context.watch<AccessCubit>().can(
      EmployeeAccess.read,
    );
    final canManagePos = context.watch<AccessCubit>().can(
      Permissions.pos.manage,
    );
    return AppModuleOverviewTemplate(
      titleKey: NavKeys.organization,
      subtitle: const AppText(OrgKeys.overviewSubtitle),
      searchLabelKey: OrgKeys.overviewSearch,
      searchHintKey: OrgKeys.overviewSearchHint,
      noResultsKey: OrgKeys.overviewNoResults,
      sections: [
        if (canListBranches || canReadEmployees || canManagePos)
          AppModuleOverviewSection(
            titleKey: OrgKeys.overviewGroup,
            entries: [
              if (canListBranches)
                AppModuleOverviewEntry(
                  icon: AppIcons.warehouses,
                  titleKey: OrgKeys.title,
                  descriptionKey: OrgKeys.branchesDescription,
                  onOpen: () => context.go(OrgRoutes.management.path),
                ),
              if (canManagePos)
                AppModuleOverviewEntry(
                  icon: AppIcons.cash,
                  titleKey: OrgPosKeys.title,
                  descriptionKey: OrgPosKeys.description,
                  onOpen: () => context.go(OrgRoutes.posTerminals.path),
                ),
              if (canReadEmployees)
                AppModuleOverviewEntry(
                  icon: AppIcons.person,
                  titleKey: EmployeeKeys.title,
                  descriptionKey: EmployeeKeys.description,
                  onOpen: () => context.go(OrgRoutes.employees.path),
                ),
            ],
          ),
        AppModuleOverviewSection(
          titleKey: OrgKeys.currenciesGroup,
          entries: [
            AppModuleOverviewEntry(
              icon: AppIcons.cash,
              titleKey: OrgKeys.currenciesTitle,
              descriptionKey: OrgKeys.currenciesDescription,
              onOpen: () => context.go(CurrenciesRoutes.currencies.path),
            ),
            AppModuleOverviewEntry(
              icon: AppIcons.trendUp,
              titleKey: OrgKeys.exchangeRatesTitle,
              descriptionKey: OrgKeys.exchangeRatesDescription,
              onOpen: () => context.go(ExchangeRatesRoutes.exchangeRates.path),
            ),
          ],
        ),
      ],
    );
  }
}
