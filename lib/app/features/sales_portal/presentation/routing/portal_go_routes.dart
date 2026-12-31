import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import '../../domain/portal_catalog_repository.dart';
import '../../domain/portal_common.dart';
import '../../domain/portal_settings_repository.dart';
import '../cubit/portal_settings_cubit.dart';
import '../pages/settings_page.dart';
import '../pages/browse_catalog.dart';
import '../pages/browse_product.dart';
import '../localization/portal_keys.dart';
import 'sales_portal_routes.dart';

List<GoRoute> buildPortalRoutes(
  AccessCubit access, {
  void Function(BuildContext, int?)? enter,
}) => [
  GoRoute(
    path: PortalRoutes.policy.path,
    name: PortalRoutes.policy.name,
    redirect: (_, _) => access.state.isReady && !PortalRoutes.canRead(access.state)
        ? AccessRoutes.denied.path
        : null,
    builder: (_, _) => BlocBuilder<AccessCubit, AccessState>(
      bloc: access,
      builder: (_, scope) {
        if (!PortalRoutes.canRead(scope)) return const SizedBox.shrink();
        final branch = scope.selectedBranchId!;
        return BlocProvider(
          key: ValueKey((scope.snapshot!.userId, branch)),
          create: (_) => PortalSettingsCubit(
            sl<PortalSettingsRepository>(), branch,
          )..read(),
          child: PortalSettingsPage(access: access),
        );
      },
    ),
  ),
  for (final route in [PortalRoutes.catalog, PortalRoutes.product])
    GoRoute(
      path: route.path,
      name: route.name,
      redirect: (_, _) =>
          access.state.isReady && !PortalRoutes.canRead(access.state)
          ? AccessRoutes.denied.path
          : null,
      builder: (context, state) => BlocBuilder<AccessCubit, AccessState>(
        bloc: access,
        builder: (context, scope) {
          if (!PortalRoutes.canRead(scope)) return const SizedBox.shrink();
          final product = route == PortalRoutes.product;
          final id = int.tryParse(state.pathParameters['productId'] ?? '');
          const audience = PortalAudience.staff;
          final branch = scope.selectedBranchId!;
          final variant = int.tryParse(
            state.uri.queryParameters['variant'] ?? '',
          );
          final key = ValueKey((scope.snapshot, branch, id, variant, audience));
          if (sl.isRegistered<PortalCatalogRepository>()) {
            final repo = sl<PortalCatalogRepository>();
            if (!product) {
              return BrowseCatalog(
                key: key,
                onCustomer: enter == null ? null : () => enter(context, id),
                repository: repo,
                branch: branch,
                audience: audience,
              );
            }
            if (id != null && id > 0) {
              return BrowseProduct(
                key: key,
                onCustomer: enter == null ? null : () => enter(context, id),
                repository: repo,
                branch: branch,
                productId: id,
                variantId: variant,
                audience: audience,
                allowBranches: access.can(PortalRoutes.otherBranches),
              );
            }
          }
          return AppPageBody(
            key: ValueKey((scope.snapshot!.userId, scope.selectedBranchId, id)),
            child: AppEmptyState(
              icon: AppIcons.products,
              titleKey: product ? PortalKeys.product : PortalKeys.title,
              descriptionKey: product && (id == null || id <= 0)
                  ? PortalKeys.missing
                  : PortalKeys.unavailable,
              action: product
                  ? AppButton(
                      PortalKeys.catalog,
                      onPressed: () => context.go(PortalRoutes.catalog.path),
                    )
                  : null,
            ),
          );
        },
      ),
    ),
];
