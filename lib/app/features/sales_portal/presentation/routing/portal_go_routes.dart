import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../localization/portal_keys.dart';
import 'sales_portal_routes.dart';

List<GoRoute> buildPortalRoutes(AccessCubit access) => [
  for (final route in [PortalRoutes.catalog, PortalRoutes.product])
    GoRoute(
      path: route.path,
      name: route.name,
      redirect: (_, _) => access.state.isReady && !PortalRoutes.canRead(access.state)
          ? AccessRoutes.denied.path
          : null,
      builder: (context, state) => BlocBuilder<AccessCubit, AccessState>(
        bloc: access,
        builder: (context, scope) {
          if (!PortalRoutes.canRead(scope)) return const SizedBox.shrink();
          final product = route == PortalRoutes.product;
          final id = int.tryParse(state.pathParameters['productId'] ?? '');
          return AppPageBody(
            key: ValueKey((scope.snapshot!.userId, scope.selectedBranchId, id)),
            child: AppEmptyState(
              icon: AppIcons.products,
              titleKey: product ? PortalKeys.product : PortalKeys.title,
              descriptionKey: product && (id == null || id <= 0)
                  ? PortalKeys.missing
                  : PortalKeys.unavailable,
              action: product
                  ? AppButton(PortalKeys.catalog,
                      onPressed: () => context.go(PortalRoutes.catalog.path))
                  : null,
            ),
          );
        },
      ),
    ),
];
