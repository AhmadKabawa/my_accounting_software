import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/storage/secure/secure_storage_service.dart';
import 'package:accounting_software/app/core/storage/secure/token_manager.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../domain/portal_catalog_repository.dart';
import '../../domain/portal_common.dart';
import '../dialogs/portal_pin_dialog.dart';
import '../localization/portal_keys.dart';
import '../pages/browse_catalog.dart';
import '../pages/browse_product.dart';
import 'sales_portal_routes.dart';

/// Replace the complete staff navigator, including overlay and inactive tabs.
/// Only a crash marker persists. The PIN never enters route or Cubit state.
class PortalLock {
  PortalLock(this.access, this.signOut, this.restore);
  final AccessCubit access;
  final Future<bool> Function() signOut;
  final VoidCallback restore;
  final restricted = ValueNotifier<GoRouter?>(null);
  static const _marker = StorageKey('sales.portal.locked');
  static SecureStorageService get _storage => sl<SecureStorageService>();
  bool busy = false;

  static Future<void> recover() async {
    if (await _storage.containsKey(_marker)) {
      await sl<TokenManager>().clearTokens();
      await _storage.delete(_marker);
    }
  }

  static bool permits(Uri uri) => !uri.hasQuery && !uri.hasFragment &&
      (uri.path == PortalRoutes.catalog.path ||
          RegExp(r'^/sales-portal/products/[1-9][0-9]*$').hasMatch(uri.path));

  Future<void> enter(BuildContext context, int? product) async {
    if (busy || restricted.value != null || !PortalRoutes.canRead(access.state)) return;
    busy = true;
    final initial = access.state;
    final guard = UnsavedChangesGuardScope.maybeOf(context)?.guard;
    try {
      if (guard != null && !await guard.confirmAll()) return;
      if (!context.mounted) return;
      bool Function(String)? verify;
      final ok = await portalPinDialog(context, entering: true, accept: (pin) {
        verify = (candidate) => candidate == pin;
        return true;
      });
      if (ok != true || !context.mounted || initial != access.state) return;
      await _storage.write(_marker, true);
      if (!context.mounted || initial != access.state) {
        await _storage.delete(_marker);
        return;
      }
      guard?.discardAll();
      final branch = initial.selectedBranchId!;
      final user = initial.snapshot!.userId;
      bool valid(AccessState s) => PortalRoutes.canRead(s) &&
          s.snapshot!.userId == user && s.selectedBranchId == branch;
      final catalog = PortalRoutes.catalog.path;
      final repo = sl<PortalCatalogRepository>();
      restricted.value = GoRouter(
        initialLocation: product == null ? catalog : PortalRoutes.productFor(product),
        overridePlatformDefaultLocation: true,
        redirect: (_, state) => permits(state.uri) ? null : catalog,
        routes: [
          for (final route in [PortalRoutes.catalog, PortalRoutes.product])
            GoRoute(
              path: route.path,
              builder: (context, state) => BlocBuilder<AccessCubit, AccessState>(
                bloc: access,
                builder: (context, scope) {
                  final id = int.tryParse(state.pathParameters['productId'] ?? '');
                  return Scaffold(
                    body: SafeArea(
                      child: Column(children: [
                        Wrap(children: [
                          if (valid(scope))
                            AppButton(
                              PortalKeys.leaveView,
                              onPressed: () => _exit(context, verify!, valid),
                            ),
                          AppButton(PortalKeys.forgotPin, onPressed: _logout),
                        ]),
                        if (valid(scope))
                          Expanded(
                            key: ValueKey((user, branch, id, PortalAudience.customer)),
                            child: id == null
                                ? BrowseCatalog(
                                    repository: repo, branch: branch,
                                    audience: PortalAudience.customer,
                                  )
                                : BrowseProduct(
                                    repository: repo, branch: branch, productId: id,
                                    audience: PortalAudience.customer,
                                    allowBranches: false,
                                  ),
                          ),
                      ]),
                    ),
                  );
                },
              ),
            ),
        ],
      );
    } finally {
      busy = false;
    }
  }

  Future<void> _exit(BuildContext context, bool Function(String) verify,
      bool Function(AccessState) valid) async {
    if (busy) return;
    busy = true;
    try {
      final ok = await portalPinDialog(context, entering: false, accept: verify);
      if (ok != true || !valid(access.state)) return;
      await access.retry();
      if (!valid(access.state)) return;
      await _storage.delete(_marker);
      if (!valid(access.state)) return;
      restore();
      _finish();
    } finally {
      busy = false;
    }
  }

  Future<void> _logout() async {
    if (busy) return;
    busy = true;
    try {
      if (await signOut()) {
        await _storage.delete(_marker);
        _finish();
      }
    } finally {
      busy = false;
    }
  }

  void _finish() {
    final old = restricted.value;
    restricted.value = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
  }
}
