import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_access.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_access.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';

class PartiesOverviewScreen extends StatelessWidget {
  const PartiesOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final partyAccess = PartyAccess(
      ready: () => access.state.isReady,
      can: access.can,
    );

    return AppModuleOverviewTemplate(
      titleKey: NavKeys.parties,
      subtitle: const AppText(PartyKeys.overviewSubtitle),
      searchLabelKey: PartyKeys.overviewSearch,
      searchHintKey: PartyKeys.overviewSearchHint,
      noResultsKey: PartyKeys.overviewNoResults,
      sections: [
        AppModuleOverviewSection(
          titleKey: PartyKeys.overviewGroup,
          entries: [
            if (OwnerAccess.canRead(access))
              AppModuleOverviewEntry(icon: AppIcons.customers, titleKey: OwnerKeys.title,
                descriptionKey: OwnerKeys.description, onOpen: () => context.go(PartiesRoutes.owners.path)),
            if (partyAccess.read(PartyKind.customer))
              AppModuleOverviewEntry(
                icon: AppIcons.customers,
                titleKey: PartyKeys.customers,
                descriptionKey: PartyKeys.customersDescription,
                onOpen: () => context.go(PartiesRoutes.customers.path),
              ),
            if (partyAccess.read(PartyKind.supplier))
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
}
