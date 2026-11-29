import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/presentation/config/catalog_hub_areas.dart';
import 'package:accounting_software/app/features/catalog/presentation/widgets/catalog_area_card.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';

class CatalogHubScreen extends StatefulWidget {
  const CatalogHubScreen({super.key});

  @override
  State<CatalogHubScreen> createState() => _CatalogHubScreenState();
}

class _CatalogHubScreenState extends State<CatalogHubScreen> {
  // [catalogD:begin]
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
  // [catalogD:end]

  @override
  Widget build(BuildContext context) {
    final groups = buildCatalogHubGroups(context);
    // [catalogD:begin]
    final term = _searchController.text.trim().toLowerCase();
    final visibleGroups = [
      for (final group in groups)
        CatalogHubGroup(group.title, [
          for (final area in group.areas)
            if (term.isEmpty ||
                area.title.tr(context: context).toLowerCase().contains(term) ||
                area.description
                    .tr(context: context)
                    .toLowerCase()
                    .contains(term))
              area,
        ]),
    ].where((group) => group.areas.isNotEmpty).toList(growable: false);
    // [catalogD:end]
    return AppPageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            titleKey: CatalogHubKeys.title,
            subtitle: AppText(
              CatalogHubKeys.subtitle,
              type: AppTextType.bodyMedium,
              color: context.ui.theme.colors.onSurfaceVariant,
            ),
          ),
          // [catalogD:begin]
          context.ui.spacing.gap(AppSpacing.md),
          AppTextField(
            controller: _searchController,
            labelKey: CatalogHubKeys.search,
            hintKey: CatalogHubKeys.searchHint,
            prefixIcon: AppIcons.search,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
          context.ui.spacing.gap(AppSpacing.lg),
          // [catalogD:end]
          if (visibleGroups.isEmpty)
            const AppText(
              CatalogHubKeys.noSearchResults,
              type: AppTextType.bodyMedium,
            )
          else
            for (final group in visibleGroups) ...[
              AppText(group.title, type: AppTextType.titleLarge),
              context.ui.spacing.gap(AppSpacing.sm),
              Wrap(
                spacing: context.ui.spacing.md,
                runSpacing: context.ui.spacing.md,
                children: [
                  for (final area in group.areas)
                    CatalogAreaCard(
                      key: ValueKey(area.title.key),
                      icon: area.icon,
                      titleKey: area.title,
                      descriptionKey: area.description,
                      onOpen: area.open,
                      // [catalogD:begin]
                      loadStats: area.loadStats,
                      // [catalogD:end]
                    ),
                ],
              ),
              context.ui.spacing.gap(AppSpacing.lg),
            ],
        ],
      ),
    );
  }
}
