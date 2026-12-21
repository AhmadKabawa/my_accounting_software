import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';

class PartyBreadcrumb extends StatelessWidget {
  const PartyBreadcrumb({super.key, required this.kind, this.detail = false,
    this.name, this.busy = false});
  final PartyKind kind;
  final bool detail;
  final String? name;
  final bool busy;

  @override
  Widget build(BuildContext context) => AppBreadcrumb(items: [
    AppBreadcrumbItem(label: NavKeys.home, onTap: busy ? null :
      () => context.goNamed(HomeRoutes.home.name)),
    const AppBreadcrumbItem(label: NavKeys.parties),
    AppBreadcrumbItem(
      label: kind == PartyKind.customer ? PartyKeys.customers : PartyKeys.suppliers,
      onTap: !detail || busy ? null : () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.goNamed(kind == PartyKind.customer
              ? PartiesRoutes.customers.name : PartiesRoutes.suppliers.name);
        }
      },
    ),
    if (detail)
      if (name != null && name!.isNotEmpty)
        AppBreadcrumbItem.text(label: name!)
      else
        const AppBreadcrumbItem(label: PartyKeys.details),
  ]);
}
