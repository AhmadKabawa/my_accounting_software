import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../domain/purchase_return_repository.dart';
import '../../domain/return_access.dart';
import '../../domain/return_query.dart';
import '../localization/return_keys.dart';
import '../pages/return_document_page.dart';
import '../pages/return_list_page.dart';
import '../widgets/invoice_returns_section.dart';

export '../localization/return_keys.dart' show ReturnKeys;

abstract final class ReturnsRoutes {
  static const list = RouteItem('/purchasing/returns', 'purchasing.returns');
  static const create = RouteItem(
    '/purchasing/returns/new',
    'purchasing.returns.new',
  );
  static const detail = RouteItem(
    '/purchasing/returns/:id',
    'purchasing.returns.detail',
  );
  static const read = ReturnAccess.read;
  static const write = ReturnAccess.write;
  static bool canReturn(AccessSnapshot? access) =>
      ReturnAccess(access).can(write);
  static bool canRead(AccessSnapshot? access) => ReturnAccess(access).can(read);
  static bool canStart(AccessSnapshot? access, int branch) {
    final scope = ReturnAccess(access);
    return scope.can(ReturnAccess.invoiceRead) &&
        scope.warehouses(branch).isNotEmpty;
  }

  static bool canStartFromWarehouse(
    AccessSnapshot? access,
    int warehouse,
    int? branch,
  ) {
    final scope = ReturnAccess(access);
    return scope.can(ReturnAccess.invoiceRead) &&
        scope.branches.any(
          (b) =>
              (branch == null || b.id == branch) &&
              scope.warehouses(b.id).any((w) => w.id == warehouse),
        );
  }

  static String newPath({int? invoice, int? warehouse, int? variant}) {
    final filters = {
      if (invoice != null) 'invoice': '$invoice',
      if (warehouse != null) 'warehouse': '$warehouse',
      if (variant != null) 'variant': '$variant',
    };
    return Uri(
      path: create.path,
      queryParameters: filters.isEmpty ? null : filters,
    ).toString();
  }

  static String detailPath(int id) => '${list.path}/$id';

  static Widget invoiceSection(int invoice, AccessSnapshot access) =>
      sl.isRegistered<PurchaseReturnRepository>() && canRead(access)
      ? InvoiceReturnsSection(
          repository: sl<PurchaseReturnRepository>(),
          invoice: invoice,
          access: ReturnAccess(access),
        )
      : const SizedBox.shrink();

  static Widget breadcrumb(
    BuildContext context, {
    bool document = false,
    VoidCallback? onList,
  }) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.purchasing,
        onTap: onList ?? () => context.go('/purchasing'),
      ),
      AppBreadcrumbItem(
        label: ReturnKeys.title,
        onTap: document ? onList ?? () => context.go(list.path) : null,
      ),
      if (document) const AppBreadcrumbItem(label: ReturnKeys.details),
    ],
  );

  static List<RouteBase> build(AccessCubit access) => [
    GoRoute(
      path: list.path,
      name: list.name,
      builder: (_, state) => ReturnListPage(
        repository: sl<PurchaseReturnRepository>(),
        access: access,
        messages: sl<FlashMessages>(),
        query: ReturnQuery.fromUri(state.uri.queryParameters),
      ),
    ),
    GoRoute(
      path: create.path,
      name: create.name,
      onExit: _confirmExit,
      builder: (_, state) => ReturnDocumentPage(
        repository: sl<PurchaseReturnRepository>(),
        access: access,
        invoice: _queryId(state, 'invoice'),
        warehouse: _queryId(state, 'warehouse'),
        variant: _queryId(state, 'variant'),
      ),
    ),
    GoRoute(
      path: detail.path,
      name: detail.name,
      onExit: _confirmExit,
      builder: (_, state) => ReturnDocumentPage(
        repository: sl<PurchaseReturnRepository>(),
        access: access,
        id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
      ),
    ),
  ];

  static int? _queryId(GoRouterState state, String key) =>
      int.tryParse(state.uri.queryParameters[key] ?? '');

  static Future<bool> _confirmExit(
    BuildContext context,
    GoRouterState state,
  ) async {
    final scope = UnsavedChangesGuardScope.maybeOf(context);
    if (scope == null) return true;
    final allowed = await scope.guard.confirmBranch(scope.activeBranchIndex);
    if (!allowed || !context.mounted) return false;
    scope.guard.discardBranch(scope.activeBranchIndex);
    return true;
  }
}
