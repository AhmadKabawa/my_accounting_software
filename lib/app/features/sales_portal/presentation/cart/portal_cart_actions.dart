import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/portal_product_models.dart';
import '../localization/portal_cart_keys.dart';
import '../pages/cart_page.dart';
import '../routing/portal_cart_routes.dart';
import '../routing/sales_portal_routes.dart';
import 'portal_cart_cubit.dart';

Future<bool> confirmCartChange(
  BuildContext context,
  PortalCartCubit cart,
) async {
  if (cart.isClosed || cart.state.busy) return false;
  final version = cart.state;
  if (!version.dirty) return true;
  return await showConfirmDialog(
        context,
        titleKey: PortalCartKeys.cart,
        messageKey: PortalCartKeys.discard,
      ) &&
      !cart.isClosed &&
      identical(version, cart.state);
}

String _target(BuildContext context) => ScreenEngine.isMobile(context)
    ? PortalCartRoutes.cart.path
    : '${PortalRoutes.catalog.path}?cart=1';

List<Widget> portalCartActions(BuildContext context) {
  final cart = context.watch<PortalCartCubit?>();
  if (cart == null) return const [];
  final count = cart.state.items.length;
  return [
    AppButton.raw(
      PortalCartKeys.cartCount.tr(
        context: context,
        namedArgs: {'count': count.toString()},
      ),
      icon: AppIcons.purchase,
      onPressed: () => context.go(_target(context)),
    ),
    AppButton(
      PortalCartKeys.orders,
      variant: AppButtonVariant.outlined,
      onPressed: () => context.go(PortalCartRoutes.orders.path),
    ),
  ];
}

Widget portalCartLayout(BuildContext context, Widget catalog) {
  final cart = context.watch<PortalCartCubit?>();
  if (cart == null) return catalog;
  final open = GoRouterState.of(context).uri.queryParameters['cart'] == '1';
  return LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= ScreenEngine.documentSplitBreakpoint;
      final page = PortalCartPage(cart: cart, panel: true);
      return Stack(
        children: [
          Row(
            children: [
              Expanded(child: catalog),
              if (open && wide) page,
            ],
          ),
          if (open && !wide) ...[
            ModalBarrier(
              dismissible: true,
              onDismiss: () => context.go(PortalRoutes.catalog.path),
            ),
            Align(alignment: AlignmentDirectional.centerEnd, child: page),
          ],
        ],
      );
    },
  );
}

VoidCallback? portalAddAction(
  BuildContext context,
  PortalProductDetails product,
  PortalVariant? variant,
) {
  final cart = context.watch<PortalCartCubit?>();
  if (cart == null || variant == null || !variant.selectable || cart.state.busy)
    return null;
  return () {
    if (cart.isClosed) return;
    if (cart.state.editable) cart.add(product, variant);
    context.go(_target(context));
  };
}
