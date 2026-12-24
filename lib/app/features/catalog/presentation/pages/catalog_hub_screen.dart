import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/presentation/config/catalog_hub_areas.dart';
import 'package:accounting_software/app/features/catalog/presentation/widgets/catalog_area_card.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';

class CatalogHubScreen extends StatelessWidget {
  const CatalogHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final groups = buildCatalogHubGroups(context);
    return AppModuleOverviewTemplate(
      titleKey: CatalogHubKeys.title,
      subtitle: AppText(
        CatalogHubKeys.subtitle,
        type: AppTextType.bodyMedium,
        color: context.ui.theme.colors.onSurfaceVariant,
      ),
      searchLabelKey: CatalogHubKeys.search,
      searchHintKey: CatalogHubKeys.searchHint,
      noResultsKey: CatalogHubKeys.noSearchResults,
      sections: [
        for (final group in groups)
          AppModuleOverviewSection(
            titleKey: group.title,
            entries: [
              for (final area in group.areas)
                AppModuleOverviewEntry(
                  icon: area.icon,
                  titleKey: area.title,
                  descriptionKey: area.description,
                  onOpen: area.open,
                  cardBuilder: (_) => CatalogAreaCard(
                    key: ValueKey(area.title.key),
                    icon: area.icon,
                    titleKey: area.title,
                    descriptionKey: area.description,
                    onOpen: area.open,
                    loadStats: area.loadStats,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
