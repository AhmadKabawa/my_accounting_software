import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/localized_app.dart';

import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_navigation_bar/app_navigation_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_sidebar/app_sidebar.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/localization/brands_keys.dart';
import 'package:accounting_software/app/features/catalog/brands/presentation/routing/brands_routes.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'package:accounting_software/app/features/catalog/units/presentation/routing/units_routes.dart';
import 'package:accounting_software/app/features/catalog/option_sets/presentation/routing/option_sets_routes.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/routing/attributes_routes.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/routing/colors_routes.dart';
import 'package:accounting_software/app/features/catalog/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/categories/presentation/routing/categories_routes.dart';
import 'package:accounting_software/app/features/catalog/genders/presentation/routing/genders_routes.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/routing/age_groups_routes.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/routing/countries_routes.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';
import 'package:accounting_software/app/features/catalog/sports/presentation/routing/sports_routes.dart';
import 'package:accounting_software/app/features/catalog/tags/presentation/routing/tags_routes.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/routing/product_types_routes.dart';
import 'package:accounting_software/app/features/catalog/materials/presentation/routing/materials_routes.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/routing/fabric_types_routes.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/routing/care_instructions_routes.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/localization/seasons_keys.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/routing/seasons_routes.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/localization/collections_keys.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/routing/collections_routes.dart';
import 'package:accounting_software/app/features/catalog/presentation/localization/catalog_hub_keys.dart';
import 'package:accounting_software/app/shell/destinations.dart';

class _PhoneSidebarTestKey implements AppKey {
  const _PhoneSidebarTestKey();

  @override
  String get key => 'test_phone_sidebar_catalog';
  @override
  String get ar => 'الكتالوج';
  @override
  String get en => 'Catalog';
}

const _phoneGroupsItem = NavBarItem.icons(
  icon: AppIcons.catalog,
  label: _PhoneSidebarTestKey(),
  children: [
    NavBarChild(
      label: BrandsKeys.title,
      icon: AppIcons.brands,
      path: '/catalog/brands',
      group: CatalogHubKeys.groupProductDefinition,
    ),
    NavBarChild(
      label: ColorsKeys.title,
      icon: AppIcons.colors,
      path: '/catalog/colors',
      group: CatalogHubKeys.groupProperties,
    ),
    NavBarChild(
      label: CountriesKeys.title,
      icon: AppIcons.countries,
      path: '/catalog/countries',
      group: CatalogHubKeys.groupClassification,
    ),
  ],
);

final _items = [
  const NavBarItem.icons(icon: AppIcons.home, label: NavKeys.home),
  const NavBarItem.icons(
    icon: AppIcons.catalog,
    label: NavKeys.catalog,
    children: [
      NavBarChild(
        label: BrandsKeys.title,
        icon: AppIcons.brands,
        path: '/catalog/brands',
      ),
    ],
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  required int activeIndex,
  String? activePath,
  ValueChanged<String>? onChild,
  bool collapsed = false,
  ValueChanged<int>? onIndex,
  List<NavBarItem>? items,
  double height = 900,
}) async {
  tester.view.physicalSize = Size(1400, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    buildTestApp(
      home: Scaffold(
        body: AppSidebar(
          items: items ?? _items,
          activeIndex: activeIndex,
          onIndexChanged: onIndex ?? (_) {},
          activePath: activePath,
          onChildSelected: onChild,
          collapsed: collapsed,
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('children show only under the selected item', (tester) async {
    await _pump(tester, activeIndex: 0);
    expect(find.text('Brands'), findsNothing);

    await _pump(tester, activeIndex: 1);
    expect(find.text('Brands'), findsOneWidget);
  });

  testWidgets('catalog sidebar shows all linked catalog features', (
    tester,
  ) async {
    await _pump(
      tester,
      activeIndex: 1,
      items: [for (final destination in appDestinations) destination.item],
      height: 2000,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(CatalogHubKeys.groupProperties.en));
    await tester.tap(find.text(CatalogHubKeys.groupClassification.en));
    await tester.pumpAndSettle();
    expect(find.text(CatalogHubKeys.materialsTitle.en), findsOneWidget);
    expect(find.text(CatalogHubKeys.fabricTypesTitle.en), findsOneWidget);
    expect(find.text('Size systems'), findsOneWidget);
    expect(find.text(CatalogHubKeys.careInstructionsTitle.en), findsOneWidget);
    expect(find.text(SeasonsKeys.title.en), findsOneWidget);
    expect(find.text(CollectionsKeys.title.en), findsOneWidget);
  });

  testWidgets('a collapsed sidebar hides children', (tester) async {
    await _pump(tester, activeIndex: 1, collapsed: true);
    expect(find.text('Brands'), findsNothing);
  });

  testWidgets('tapping a child reports its path', (tester) async {
    String? opened;
    await _pump(tester, activeIndex: 1, onChild: (p) => opened = p);
    await tester.tap(find.text('Brands'));
    expect(opened, '/catalog/brands');
  });

  testWidgets('one tap opens or closes the list and never navigates', (
    tester,
  ) async {
    final taps = <int>[];
    await _pump(tester, activeIndex: 0, onIndex: taps.add);
    await tester.tap(find.text('Catalog'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(taps, isEmpty);
    expect(find.text('Brands'), findsOneWidget);
    await tester.tap(find.text('Catalog'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(taps, isEmpty);
    expect(find.text('Brands'), findsNothing);
  });

  testWidgets('the Overview row opens the parent page', (tester) async {
    final taps = <int>[];
    await _pump(tester, activeIndex: 0, onIndex: taps.add);
    await tester.tap(find.text('Catalog'));
    await tester.pumpAndSettle();
    expect(taps, isEmpty);
    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();
    expect(taps, [1]);
  });

  testWidgets('Overview is selected on the section root route', (tester) async {
    await _pump(tester, activeIndex: 1, activePath: '/catalog');

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Overview' &&
            widget.properties.selected == true,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Catalog' &&
            widget.properties.selected == false &&
            widget.properties.expanded == true,
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'active child has one fill and no tree line or parent indicator',
    (tester) async {
      await _pump(tester, activeIndex: 1, activePath: '/catalog/brands');

      final treeLines = find.byWidgetPredicate((widget) {
        if (widget is! DecoratedBox || widget.decoration is! BoxDecoration) {
          return false;
        }
        final border = (widget.decoration as BoxDecoration).border;
        return border is BorderDirectional && border.start != BorderSide.none;
      });
      expect(treeLines, findsNothing);

      final scheme = Theme.of(
        tester.element(find.byType(AppSidebar)),
      ).colorScheme;
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Material && widget.color == scheme.primaryContainer,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('only one list is open: choosing another page closes it', (
    tester,
  ) async {
    int active = 1;
    late StateSetter update;
    await tester.pumpWidget(
      buildTestApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return Scaffold(
              body: AppSidebar(
                items: _items,
                activeIndex: active,
                onIndexChanged: (i) => setState(() => active = i),
                activePath: active == 1 ? '/catalog/brands' : '/',
              ),
            );
          },
        ),
      ),
    );
    expect(find.text('Brands'), findsOneWidget);
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
    expect(find.text('Brands'), findsNothing);
    update(() {});
  });

  testWidgets('icon-only mode shows the children as icons under the parent', (
    tester,
  ) async {
    await _pump(tester, activeIndex: 1, collapsed: true);
    expect(
      find.byIcon((AppIcons.brands as MaterialIconData).data),
      findsOneWidget,
    );
    expect(find.text('Brands'), findsNothing);
  });

  test('the catalog destination children point at the real routes', () {
    final catalog = appDestinations[1].item;
    expect(catalog.children.map((child) => child.path), [
      // Product definition
      BrandsRoutes.brands.path,
      ProductsRoutes.products.path,
      CategoriesRoutes.categories.path,
      ProductTypesRoutes.productTypes.path,
      UnitsRoutes.units.path,
      // Properties and specifications
      AttributesRoutes.attributes.path,
      OptionSetsRoutes.optionSets.path,
      SizeSystemsRoutes.sizeSystems.path,
      ColorsRoutes.colors.path,
      MaterialsRoutes.materials.path,
      FabricTypesRoutes.fabricTypes.path,
      // Descriptive classification
      TagsRoutes.tags.path,
      CareInstructionsRoutes.careInstructions.path,
      SeasonsRoutes.seasons.path,
      CollectionsRoutes.collections.path,
      SportsRoutes.sports.path,
      GendersRoutes.genders.path,
      AgeGroupsRoutes.ageGroups.path,
      CountriesRoutes.countries.path,
    ]);
  });

  test('the catalog children sit under the three hub headings, all kept', () {
    final groups = appDestinations[1].item.groups;
    expect(groups.map((group) => group.title), [
      CatalogHubKeys.groupProductDefinition,
      CatalogHubKeys.groupProperties,
      CatalogHubKeys.groupClassification,
    ]);
    expect(groups.map((group) => group.children.length), [5, 6, 8]);
    expect(
      groups.expand((group) => group.children).length,
      appDestinations[1].item.children.length,
    );
  });

  test('children without a group stay in one heading-less group, in order', () {
    const item = NavBarItem.icons(
      icon: AppIcons.catalog,
      label: NavKeys.catalog,
      children: [
        NavBarChild(label: BrandsKeys.title, icon: AppIcons.brands, path: '/a'),
        NavBarChild(
          label: SeasonsKeys.title,
          icon: AppIcons.seasons,
          path: '/b',
          group: CatalogHubKeys.groupClassification,
        ),
        NavBarChild(
          label: CollectionsKeys.title,
          icon: AppIcons.collections,
          path: '/c',
        ),
      ],
    );
    expect(item.groups.map((group) => group.title), [
      null,
      CatalogHubKeys.groupClassification,
    ]);
    expect(item.groups.first.children.map((child) => child.path), ['/a', '/c']);
  });

  testWidgets(
    'phone groups open independently and survive sidebar recreation',
    (tester) async {
      await _pump(
        tester,
        activeIndex: 0,
        activePath: '/catalog/brands',
        items: const [_phoneGroupsItem],
        height: 1200,
      );
      await tester.pumpAndSettle();
      expect(find.text(BrandsKeys.title.en), findsOneWidget);
      expect(find.text(ColorsKeys.title.en), findsNothing);
      expect(find.text(CountriesKeys.title.en), findsNothing);

      await tester.tap(find.text(CatalogHubKeys.groupProperties.en));
      await tester.tap(find.text(CatalogHubKeys.groupClassification.en));
      await tester.pumpAndSettle();
      expect(find.text(ColorsKeys.title.en), findsOneWidget);
      expect(find.text(CountriesKeys.title.en), findsOneWidget);

      await tester.tap(find.text(CatalogHubKeys.groupProperties.en));
      await tester.pumpAndSettle();
      expect(find.text(ColorsKeys.title.en), findsNothing);
      expect(find.text(CountriesKeys.title.en), findsOneWidget);

      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: AppSidebar(
              key: const ValueKey('recreated-phone-sidebar'),
              items: const [_phoneGroupsItem],
              activeIndex: 0,
              activePath: '/catalog/brands',
              onIndexChanged: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(ColorsKeys.title.en), findsNothing);
      expect(find.text(CountriesKeys.title.en), findsOneWidget);
    },
  );

  test('child active matching accepts nested routes', () {
    const child = NavBarChild(
      label: BrandsKeys.title,
      icon: AppIcons.brands,
      path: '/catalog/brands',
    );
    expect(AppSidebar.isChildActive(child, '/catalog/brands/brand-1'), isTrue);
    expect(AppSidebar.isChildActive(child, '/catalog/categories'), isFalse);
  });

  testWidgets('the open list shows the headings of the groups', (tester) async {
    await _pump(
      tester,
      activeIndex: 1,
      items: [for (final destination in appDestinations) destination.item],
      height: 2000,
    );
    await tester.pumpAndSettle();
    expect(find.text(CatalogHubKeys.groupProductDefinition.en), findsOneWidget);
    expect(find.text(CatalogHubKeys.groupProperties.en), findsOneWidget);
    expect(find.text(CatalogHubKeys.groupClassification.en), findsOneWidget);
  });
}
