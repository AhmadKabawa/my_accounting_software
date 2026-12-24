import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/presentation/routing/pricing_routes.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/features/costs/presentation/routing/costs_routes.dart';

class PricingOverviewScreen extends StatelessWidget {
  const PricingOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) => AppModuleOverviewTemplate(
    titleKey: PricingKeys.title,
    subtitle: const AppText(PricingKeys.overviewSubtitle),
    searchLabelKey: PricingKeys.overviewSearch,
    searchHintKey: PricingKeys.overviewSearchHint,
    noResultsKey: PricingKeys.overviewNoResults,
    sections: [
      AppModuleOverviewSection(
        titleKey: PricingKeys.overviewGroup,
        entries: [
          AppModuleOverviewEntry(
            icon: AppIcons.cash,
            titleKey: PricingKeys.titleLists,
            descriptionKey: PricingKeys.listsDescription,
            onOpen: () => context.go(PricingRoutes.priceLists.path),
          ),
          AppModuleOverviewEntry(
            icon: AppIcons.trendUp,
            titleKey: PricingKeys.titleRules,
            descriptionKey: PricingKeys.rulesDescription,
            onOpen: () => context.go(PricingRoutes.priceRules.path),
          ),
        ],
      ),
      AppModuleOverviewSection(
        titleKey: PricingKeys.costsGroup,
        entries: [
          AppModuleOverviewEntry(
            icon: AppIcons.cash,
            titleKey: CostsKeys.title,
            descriptionKey: PricingKeys.costsDescription,
            onOpen: () => context.go(CostsRoutes.costs.path),
          ),
          AppModuleOverviewEntry(
            icon: AppIcons.cash,
            titleKey: CostsKeys.historyTitle,
            descriptionKey: PricingKeys.costHistoryDescription,
            onOpen: () => context.go(CostsRoutes.history.path),
          ),
        ],
      ),
      AppModuleOverviewSection(
        titleKey: PricingKeys.alertsGroup,
        entries: [
                    AppModuleOverviewEntry(
                      icon: AppIcons.warning,
                      titleKey: PricingKeys.titleAlerts,
                      descriptionKey: PricingKeys.alertsDescription,
                      onOpen: () => context.go(PricingRoutes.priceAlerts.path),
                    ),
        ],
      ),
    ],
  );
}
