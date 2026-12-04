import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/presentation/widgets/catalog_area_card.dart';
import 'package:dartz/dartz.dart' show Either;
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/usecase/get_brand_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/colors/domain/usecase/get_color_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/attributes/domain/usecase/get_attribute_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/units/domain/usecase/get_unit_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/option_sets/domain/usecase/get_option_set_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/domain/usecase/size_systems_use_cases.dart';
import 'package:accounting_software/app/features/catalog/tags/domain/usecase/get_tag_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/sports/domain/usecase/get_sport_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/genders/domain/usecase/get_gender_stats_use_case.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/localization/brands_keys.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/routing/countries_routes.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/routing/brands_routes.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/routing/colors_routes.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/localization/categories_keys.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/routing/categories_routes.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/localization/products_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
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

List<CatalogHubGroup> buildCatalogHubGroups(BuildContext context) {
  return [
    CatalogHubGroup(CatalogHubKeys.groupProductDefinition, [
      CatalogHubArea(
        AppIcons.products,
        ProductsKeys.title,
        CatalogHubKeys.productsDescription,
        () => context.go(ProductsRoutes.products.path),
        routePath: ProductsRoutes.products.path,
      ),
      CatalogHubArea(
        AppIcons.brands,
        BrandsKeys.title,
        CatalogHubKeys.brandsDescription,
        () => context.go(BrandsRoutes.brands.path),
        routePath: BrandsRoutes.brands.path,
        loadStats: () => _loadStats(
          () => sl<GetBrandStatsUseCase>()(NoParams()),
          (stats) => stats.active,
          (stats) => stats.inactive,
        ),
      ),
      CatalogHubArea(
        AppIcons.categories,
        CategoriesKeys.title,
        CatalogHubKeys.categoriesDescription,
        () => context.go(CategoriesRoutes.categories.path),
        routePath: CategoriesRoutes.categories.path,
      ),
      CatalogHubArea(
        AppIcons.productTypes,
        ProductTypesKeys.title,
        ProductTypesKeys.hubDescription,
        () => context.go(ProductTypesRoutes.productTypes.path),
        routePath: ProductTypesRoutes.productTypes.path,
      ),
      CatalogHubArea(
        AppIcons.units,
        UnitsKeys.title,
        CatalogHubKeys.unitsDescription,
        () => context.go(UnitsRoutes.units.path),
        routePath: UnitsRoutes.units.path,
        loadStats: () => _loadStats(
          () => sl<GetUnitStatsUseCase>()(NoParams()),
          (stats) => stats.active,
          (stats) => stats.inactive,
        ),
      ),
    ]),
    CatalogHubGroup(CatalogHubKeys.groupProperties, [
      CatalogHubArea(
        AppIcons.attributes,
        AttributesKeys.title,
        CatalogHubKeys.attributesDescription,
        () => context.go(AttributesRoutes.attributes.path),
        routePath: AttributesRoutes.attributes.path,
        loadStats: () => _loadStats(
          () => sl<GetAttributeStatsUseCase>()(NoParams()),
          (stats) => stats.active,
          (stats) => stats.inactive,
        ),
      ),
      CatalogHubArea(
        AppIcons.sizeSystems,
        SizeSystemsKeys.systemsTitle,
        SizeSystemsKeys.hubDescription,
        () => context.go(SizeSystemsRoutes.sizeSystems.path),
        routePath: SizeSystemsRoutes.sizeSystems.path,
        loadStats: () => _loadStats(
          () => sl<GetSizeSystemStatsUseCase>()(NoParams()),
          (stats) => stats.active,
          (stats) => stats.inactive,
        ),
      ),
      CatalogHubArea(
        AppIcons.optionSets,
        OptionSetsKeys.title,
        CatalogHubKeys.optionSetsDescription,
        () => context.go(OptionSetsRoutes.optionSets.path),
        routePath: OptionSetsRoutes.optionSets.path,
        loadStats: () => _loadStats(
          () => sl<GetOptionSetStatsUseCase>()(NoParams()),
          (stats) => stats.active,
          (stats) => stats.inactive,
        ),
      ),
      CatalogHubArea(
        AppIcons.colors,
        ColorsKeys.title,
        CatalogHubKeys.colorsDescription,
        () => context.go(ColorsRoutes.colors.path),
        routePath: ColorsRoutes.colors.path,
        loadStats: () => _loadStats(
          () => sl<GetColorStatsUseCase>()(NoParams()),
          (stats) => stats.active,
          (stats) => stats.inactive,
        ),
      ),
      CatalogHubArea(
        AppIcons.materials,
        CatalogHubKeys.materialsTitle,
        CatalogHubKeys.materialsDescription,
        () => context.go(MaterialsRoutes.materials.path),
        routePath: MaterialsRoutes.materials.path,
      ),
      CatalogHubArea(
        AppIcons.fabricTypes,
        CatalogHubKeys.fabricTypesTitle,
        CatalogHubKeys.fabricTypesDescription,
        () => context.go(FabricTypesRoutes.fabricTypes.path),
        routePath: FabricTypesRoutes.fabricTypes.path,
      ),
    ]),
    CatalogHubGroup(CatalogHubKeys.groupClassification, [
      CatalogHubArea(
        AppIcons.tags,
        TagsKeys.title,
        CatalogHubKeys.tagsDescription,
        () => context.go(TagsRoutes.tags.path),
        routePath: TagsRoutes.tags.path,
        loadStats: () => _loadStats(
          () => sl<GetTagStatsUseCase>()(NoParams()),
          (stats) => stats.active,
          (stats) => stats.inactive,
        ),
      ),
      CatalogHubArea(
        AppIcons.careInstructions,
        CareInstructionsKeys.title,
        CatalogHubKeys.careInstructionsDescription,
        () => context.go(CareInstructionsRoutes.careInstructions.path),
        routePath: CareInstructionsRoutes.careInstructions.path,
      ),
      CatalogHubArea(
        AppIcons.seasons,
        SeasonsKeys.title,
        CatalogHubKeys.seasonsDescription,
        () => context.go(SeasonsRoutes.seasons.path),
        routePath: SeasonsRoutes.seasons.path,
      ),
      CatalogHubArea(
        AppIcons.collections,
        CollectionsKeys.title,
        CatalogHubKeys.collectionsDescription,
        () => context.go(CollectionsRoutes.collections.path),
        routePath: CollectionsRoutes.collections.path,
      ),
      CatalogHubArea(
        AppIcons.sports,
        SportsKeys.title,
        CatalogHubKeys.sportsDescription,
        () => context.go(SportsRoutes.sports.path),
        routePath: SportsRoutes.sports.path,
        loadStats: () => _loadStats(
          () => sl<GetSportStatsUseCase>()(NoParams()),
          (stats) => stats.active,
          (stats) => stats.inactive,
        ),
      ),
      CatalogHubArea(
        AppIcons.genders,
        GendersKeys.title,
        CatalogHubKeys.gendersDescription,
        () => context.go(GendersRoutes.genders.path),
        routePath: GendersRoutes.genders.path,
        loadStats: () => _loadStats(
          () => sl<GetGenderStatsUseCase>()(NoParams()),
          (stats) => stats.active,
          (stats) => stats.inactive,
        ),
      ),
      CatalogHubArea(
        AppIcons.ageGroups,
        AgeGroupsKeys.title,
        CatalogHubKeys.ageGroupsDescription,
        () => context.go(AgeGroupsRoutes.ageGroups.path),
        routePath: AgeGroupsRoutes.ageGroups.path,
      ),
      CatalogHubArea(
        AppIcons.countries,
        CountriesKeys.title,
        CatalogHubKeys.countriesDescription,
        () => context.go(CountriesRoutes.countries.path),
        routePath: CountriesRoutes.countries.path,
      ),
    ]),
  ];
}

class CatalogHubGroup {
  const CatalogHubGroup(this.title, this.areas);
  final AppKey title;
  final List<CatalogHubArea> areas;
}

class CatalogHubArea {
  const CatalogHubArea(
    this.icon,
    this.title,
    this.description,
    this.open, {
    this.loadStats,
    this.routePath,
  });
  final AppIconData icon;
  final AppKey title;
  final AppKey description;
  final VoidCallback open;
  final Future<CatalogAreaStats?> Function()? loadStats;
  final String? routePath;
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
