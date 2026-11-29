import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/localization/size_systems_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';

/// Catalog > Size systems.
Widget systemsBreadcrumb(BuildContext context) => AppBreadcrumb(
  items: [
    AppBreadcrumbItem(
      label: NavKeys.catalog,
      onTap: () => context.go(CatalogRoutes.hub.path),
    ),
    const AppBreadcrumbItem(label: SizeSystemsKeys.systemsTitle),
  ],
);

/// Catalog > Size systems > <system name> > Groups.
Widget groupsBreadcrumb(BuildContext context, {SizeRouteContext? labels}) =>
    AppBreadcrumb(
      items: [
        AppBreadcrumbItem(
          label: NavKeys.catalog,
          onTap: () => context.go(CatalogRoutes.hub.path),
        ),
        AppBreadcrumbItem(
          label: SizeSystemsKeys.systemsTitle,
          onTap: () => context.go(SizeSystemsRoutes.sizeSystems.path),
        ),
        if (labels?.systemName != null)
          AppBreadcrumbItem.text(label: labels!.systemName!),
        const AppBreadcrumbItem(label: SizeSystemsKeys.groupsTitle),
      ],
    );

/// Catalog > Size systems > <system name> > <group name> > Sizes.
Widget sizesBreadcrumb(
  BuildContext context, {
  required int systemId,
  SizeRouteContext? labels,
}) => AppBreadcrumb(
  items: [
    AppBreadcrumbItem(
      label: NavKeys.catalog,
      onTap: () => context.go(CatalogRoutes.hub.path),
    ),
    AppBreadcrumbItem(
      label: SizeSystemsKeys.systemsTitle,
      onTap: () => context.go(SizeSystemsRoutes.sizeSystems.path),
    ),
    if (labels?.systemName != null)
      AppBreadcrumbItem.text(
        label: labels!.systemName!,
        onTap: () => context.go(
          SizeSystemsRoutes.groups(systemId),
          extra: SizeRouteContext(systemName: labels.systemName),
        ),
      ),
    if (labels?.groupName != null)
      AppBreadcrumbItem.text(label: labels!.groupName!),
    const AppBreadcrumbItem(label: SizeSystemsKeys.sizesTitle),
  ],
);

/// Optional header content outside the breadcrumb; names now live in the trail.
List<Widget> parentHeader(SizeRouteContext? labels) => const [];
