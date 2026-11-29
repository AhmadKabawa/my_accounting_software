import 'package:flutter/material.dart';
// [catalogD:begin]
import 'package:dartz/dartz.dart' show Either;
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/presentation/widgets/catalog_area_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/usecase/get_brand_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/usecase/get_color_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/attributes/domain/usecase/get_attribute_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/units/domain/usecase/get_unit_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/option_sets/domain/usecase/get_option_set_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/usecase/size_systems_use_cases.dart';
import 'package:accounting_software/app/features/catalog/tags/domain/usecase/get_tag_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/sports/domain/usecase/get_sport_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/genders/domain/usecase/get_gender_stats_use_case.dart';
// [catalogD:end]
import 'package:accounting_software/app/features/catalog/brands/presentation/localization/brands_keys.dart';
// [catalogD:begin]
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/routing/countries_routes.dart';
// [catalogD:end]
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/routing/brands_routes.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/routing/colors_routes.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/localization/categories_keys.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/routing/categories_routes.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/routing/product_types_routes.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/localization/units_keys.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/routing/units_routes.dart';
import 'package:accounting_software/app/features/catalog/option_sets/presentation/localization/option_sets_keys.dart';
import 'package:accounting_software/app/features/catalog/option_sets/presentation/routing/option_sets_routes.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/routing/attributes_routes.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/localization/size_systems_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';
import 'package:accounting_software/app/features/catalog/tags/presentation/localization/tags_keys.dart';
import 'package:accounting_software/app/features/catalog/tags/presentation/routing/tags_routes.dart';
import 'package:accounting_software/app/features/catalog/sports/presentation/localization/sports_keys.dart';
import 'package:accounting_software/app/features/catalog/sports/presentation/routing/sports_routes.dart';
import 'package:accounting_software/app/features/catalog/genders/presentation/localization/genders_keys.dart';
import 'package:accounting_software/app/features/catalog/genders/presentation/routing/genders_routes.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/localization/age_groups_keys.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/routing/age_groups_routes.dart';
import 'package:accounting_software/app/features/catalog/materials/presentation/routing/materials_routes.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/routing/fabric_types_routes.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/localization/care_instructions_keys.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/routing/care_instructions_routes.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/localization/seasons_keys.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/routing/seasons_routes.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/localization/collections_keys.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/routing/collections_routes.dart';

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
    // [catalogD:begin]
    final groups = [
      _CatalogGroup(CatalogHubKeys.groupProductDefinition, [
        _CatalogArea(
          AppIcons.brands,
          BrandsKeys.title,
          CatalogHubKeys.brandsDescription,
          () => context.go(BrandsRoutes.brands.path),
          loadStats: () => _loadStats(
            () => sl<GetBrandStatsUseCase>()(NoParams()),
            (stats) => stats.active,
            (stats) => stats.inactive,
          ),
        ),
        _CatalogArea(
          AppIcons.checklist,
          CategoriesKeys.title,
          CatalogHubKeys.categoriesDescription,
          () => context.go(CategoriesRoutes.categories.path),
        ),
        _CatalogArea(
          AppIcons.productTypes,
          ProductTypesKeys.title,
          ProductTypesKeys.hubDescription,
          () => context.go(ProductTypesRoutes.productTypes.path),
        ),
        _CatalogArea(
          AppIcons.units,
          UnitsKeys.title,
          CatalogHubKeys.unitsDescription,
          () => context.go(UnitsRoutes.units.path),
          loadStats: () => _loadStats(
            () => sl<GetUnitStatsUseCase>()(NoParams()),
            (stats) => stats.active,
            (stats) => stats.inactive,
          ),
        ),
        _CatalogArea(
          AppIcons.countries,
          CountriesKeys.title,
          CatalogHubKeys.countriesDescription,
          () => context.go(CountriesRoutes.countries.path),
        ),
      ]),
      _CatalogGroup(CatalogHubKeys.groupProperties, [
        _CatalogArea(
          AppIcons.attributes,
          AttributesKeys.title,
          CatalogHubKeys.attributesDescription,
          () => context.go(AttributesRoutes.attributes.path),
          loadStats: () => _loadStats(
            () => sl<GetAttributeStatsUseCase>()(NoParams()),
            (stats) => stats.active,
            (stats) => stats.inactive,
          ),
        ),
        _CatalogArea(
          AppIcons.sizeSystems,
          SizeSystemsKeys.systemsTitle,
          SizeSystemsKeys.hubDescription,
          () => context.go(SizeSystemsRoutes.sizeSystems.path),
          loadStats: () => _loadStats(
            () => sl<GetSizeSystemStatsUseCase>()(NoParams()),
            (stats) => stats.active,
            (stats) => stats.inactive,
          ),
        ),
        _CatalogArea(
          AppIcons.optionSets,
          OptionSetsKeys.title,
          CatalogHubKeys.optionSetsDescription,
          () => context.go(OptionSetsRoutes.optionSets.path),
          loadStats: () => _loadStats(
            () => sl<GetOptionSetStatsUseCase>()(NoParams()),
            (stats) => stats.active,
            (stats) => stats.inactive,
          ),
        ),
        _CatalogArea(
          AppIcons.colors,
          ColorsKeys.title,
          CatalogHubKeys.colorsDescription,
          () => context.go(ColorsRoutes.colors.path),
          loadStats: () => _loadStats(
            () => sl<GetColorStatsUseCase>()(NoParams()),
            (stats) => stats.active,
            (stats) => stats.inactive,
          ),
        ),
        _CatalogArea(
          AppIcons.materials,
          CatalogHubKeys.materialsTitle,
          CatalogHubKeys.materialsDescription,
          () => context.go(MaterialsRoutes.materials.path),
        ),
        _CatalogArea(
          AppIcons.fabricTypes,
          CatalogHubKeys.fabricTypesTitle,
          CatalogHubKeys.fabricTypesDescription,
          () => context.go(FabricTypesRoutes.fabricTypes.path),
        ),
      ]),
      _CatalogGroup(CatalogHubKeys.groupClassification, [
        _CatalogArea(
          AppIcons.tags,
          TagsKeys.title,
          CatalogHubKeys.tagsDescription,
          () => context.go(TagsRoutes.tags.path),
          loadStats: () => _loadStats(
            () => sl<GetTagStatsUseCase>()(NoParams()),
            (stats) => stats.active,
            (stats) => stats.inactive,
          ),
        ),
        _CatalogArea(
          AppIcons.careInstructions,
          CareInstructionsKeys.title,
          CatalogHubKeys.careInstructionsDescription,
          () => context.go(CareInstructionsRoutes.careInstructions.path),
        ),
        _CatalogArea(
          AppIcons.seasons,
          SeasonsKeys.title,
          CatalogHubKeys.seasonsDescription,
          () => context.go(SeasonsRoutes.seasons.path),
        ),
        _CatalogArea(
          AppIcons.collections,
          CollectionsKeys.title,
          CatalogHubKeys.collectionsDescription,
          () => context.go(CollectionsRoutes.collections.path),
        ),
        _CatalogArea(
          AppIcons.sports,
          SportsKeys.title,
          CatalogHubKeys.sportsDescription,
          () => context.go(SportsRoutes.sports.path),
          loadStats: () => _loadStats(
            () => sl<GetSportStatsUseCase>()(NoParams()),
            (stats) => stats.active,
            (stats) => stats.inactive,
          ),
        ),
        _CatalogArea(
          AppIcons.genders,
          GendersKeys.title,
          CatalogHubKeys.gendersDescription,
          () => context.go(GendersRoutes.genders.path),
          loadStats: () => _loadStats(
            () => sl<GetGenderStatsUseCase>()(NoParams()),
            (stats) => stats.active,
            (stats) => stats.inactive,
          ),
        ),
        _CatalogArea(
          AppIcons.ageGroups,
          AgeGroupsKeys.title,
          CatalogHubKeys.ageGroupsDescription,
          () => context.go(AgeGroupsRoutes.ageGroups.path),
        ),
      ]),
    ];
    // [catalogD:end]
    // [catalogD:begin]
    final term = _searchController.text.trim().toLowerCase();
    final visibleGroups = [
      for (final group in groups)
        _CatalogGroup(group.title, [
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

class _CatalogGroup {
  const _CatalogGroup(this.title, this.areas);
  final AppKey title;
  final List<_CatalogArea> areas;
}

class _CatalogArea {
  // [catalogD:begin]
  const _CatalogArea(
    this.icon,
    this.title,
    this.description,
    this.open, {
    this.loadStats,
  });
  final AppIconData icon;
  final AppKey title;
  final AppKey description;
  final VoidCallback open;
  final Future<CatalogAreaStats?> Function()? loadStats;
}

Future<CatalogAreaStats?> _loadStats<T>(
  Future<Either<Failure, T>> Function() load,
  int Function(T) activeCount,
  int Function(T) inactiveCount,
) async {
  try {
    final result = await load();
    return result.fold(
      (_) => null,
      (stats) => CatalogAreaStats(
        active: activeCount(stats),
        inactive: inactiveCount(stats),
      ),
    );
  } catch (_) {
    return null;
  }
}

// [catalogD:end]
