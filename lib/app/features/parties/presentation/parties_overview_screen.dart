import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';

class PartiesOverviewScreen extends StatelessWidget {
  const PartiesOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) => AppModuleOverviewTemplate(
    titleKey: NavKeys.parties,
    subtitle: const AppText(PartyKeys.overviewSubtitle),
    searchLabelKey: PartyKeys.overviewSearch,
    searchHintKey: PartyKeys.overviewSearchHint,
    noResultsKey: PartyKeys.overviewNoResults,
    sections: [
      AppModuleOverviewSection(
        titleKey: PartyKeys.overviewGroup,
        entries: [
          AppModuleOverviewEntry(
            icon: AppIcons.customers,
            titleKey: PartyKeys.customers,
            descriptionKey: PartyKeys.customersDescription,
            onOpen: () => context.go(PartiesRoutes.customers.path),
          ),
          AppModuleOverviewEntry(
            icon: AppIcons.person,
            titleKey: PartyKeys.suppliers,
            descriptionKey: PartyKeys.suppliersDescription,
            onOpen: () => context.go(PartiesRoutes.suppliers.path),
          ),
        ],
      ),
    ],
  );
}
