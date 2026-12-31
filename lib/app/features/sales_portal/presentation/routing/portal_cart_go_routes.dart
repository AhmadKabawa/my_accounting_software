import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/portal_cart_repository.dart';
import '../cart/portal_cart_actions.dart';
import '../cart/portal_cart_cubit.dart';
import '../cart/portal_cart_state.dart';
import '../pages/cart_page.dart';
import '../pages/my_orders_page.dart';
import 'portal_cart_routes.dart';
import 'sales_portal_routes.dart';

/// The branch navigator keeps one draft across catalog, scan, detail and orders.
/// Replacing the authorization scope disposes it, including outstanding requests.
ShellRoute buildPortalBranch(AccessCubit access, List<RouteBase> browse) =>
    ShellRoute(
      builder: (context, state, child) => BlocBuilder<AccessCubit, AccessState>(
        bloc: access,
        builder: (context, scope) {
          if (!PortalCartRoutes.allowed(scope) ||
              !sl.isRegistered<PortalCartRepository>()) {
            return child;
          }
          final branchId = scope.selectedBranchId!;
          return BlocProvider(
            key: ValueKey((scope.snapshot!.userId, branchId)),
            create: (_) =>
                PortalCartCubit(branchId, sl<PortalCartRepository>()),
            child: _Guard(child: child),
          );
        },
      ),
      routes: [...browse, ...buildPortalCartRoutes(access)],
    );

class _Guard extends StatefulWidget {
  const _Guard({required this.child});
  final Widget child;
  @override
  State<_Guard> createState() => _GuardState();
}

class _GuardState extends State<_Guard> {
  UnsavedChangesGuard? guard;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    guard = UnsavedChangesGuardScope.maybeOf(context)?.guard;
  }

  @override
  void dispose() {
    guard?.unregister(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<PortalCartCubit, PortalCartState>(
        listenWhen: (a, b) => a.dirty != b.dirty || a.busy != b.busy,
        listener: (context, state) {
          final cart = context.read<PortalCartCubit>();
          guard?.updateForm(
            key: this,
            branchIndex: 12,
            dirty: state.dirty || state.busy,
            confirm: () => confirmCartChange(context, cart),
            discard: cart.reset,
          );
        },
        child: widget.child,
      );
}

List<GoRoute> buildPortalCartRoutes(AccessCubit access) => [
  for (final route in [
    PortalCartRoutes.cart,
    PortalCartRoutes.saved,
    PortalCartRoutes.orders,
  ])
    GoRoute(
      path: route.path,
      name: route.name,
      redirect: (_, _) =>
          access.state.isReady && !PortalCartRoutes.allowed(access.state)
          ? AccessRoutes.denied.path
          : null,
      builder: (context, state) {
        final cart = context.watch<PortalCartCubit?>();
        if (cart == null) return const SizedBox.shrink();
        if (route == PortalCartRoutes.orders)
          return PortalOrdersPage(key: ObjectKey(cart), cart: cart);
        final id = state.pathParameters['uuid'];
        return id == null
            ? PortalCartPage(key: ObjectKey(cart), cart: cart)
            : _Saved(key: ValueKey((cart, id)), cart: cart, uuid: id);
      },
    ),
];

class _Saved extends StatefulWidget {
  const _Saved({super.key, required this.cart, required this.uuid});
  final PortalCartCubit cart;
  final String uuid;
  @override
  State<_Saved> createState() => _SavedState();
}

class _SavedState extends State<_Saved> {
  bool ready = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final cart = widget.cart;
      if (!await confirmCartChange(context, cart)) {
        if (mounted) context.go(PortalRoutes.catalog.path);
        return;
      }
      if (!mounted || cart.isClosed) return;
      await cart.load(widget.uuid);
      if (mounted && !cart.isClosed) setState(() => ready = true);
    });
  }

  @override
  Widget build(BuildContext context) =>
      ready ? PortalCartPage(cart: widget.cart) : const SizedBox.shrink();
}
