import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb_keys.dart';

class FinanceBreadcrumb extends StatelessWidget {
  const FinanceBreadcrumb({
    super.key,
    required this.section,
    this.parentName,
    this.parentLoading = false,
    this.onSectionTap,
  });

  final AppKey section;
  final String? parentName;
  final bool parentLoading;
  final VoidCallback? onSectionTap;

  @override
  Widget build(BuildContext context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.home,
        onTap: () => context.goNamed(HomeRoutes.home.name),
      ),
      const AppBreadcrumbItem(label: NavKeys.finance),
      AppBreadcrumbItem(label: section, onTap: onSectionTap),
      if (parentLoading)
        AppBreadcrumbItem.text(
          label: FinanceBreadcrumbKeys.loadingParent.tr(context: context),
        )
      else if (parentName != null && parentName!.trim().isNotEmpty)
        AppBreadcrumbItem.text(label: parentName!.trim()),
    ],
  );
}
