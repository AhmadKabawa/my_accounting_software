import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/routing/returns_routes.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';

class PurchasingOverviewScreen extends StatelessWidget {
  const PurchasingOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AccessCubit?>()?.state;
    final snapshot = state?.isReady == true ? state?.snapshot : null;
    return AppModuleOverviewTemplate(
      titleKey: NavKeys.purchasing,
      subtitle: const AppText(PurchasingInvoiceKeys.overviewSubtitle),
      searchLabelKey: PurchasingInvoiceKeys.overviewSearch,
      searchHintKey: PurchasingInvoiceKeys.overviewSearchHint,
      noResultsKey: PurchasingInvoiceKeys.overviewNoResults,
      sections: [
        AppModuleOverviewSection(
          titleKey: PurchasingInvoiceKeys.overviewGroup,
          entries: [
            if (state == null ||
                PurchaseInvoiceAccess.can(
                  snapshot,
                  PurchaseInvoiceAccess.viewPermission,
                ))
              AppModuleOverviewEntry(
                icon: AppIcons.purchase,
                titleKey: PurchasingInvoiceKeys.title,
                descriptionKey: PurchasingInvoiceKeys.invoicesDescription,
                onOpen: () => context.go(PurchaseInvoicesRoutes.list.path),
              ),
            if (ReturnsRoutes.canRead(snapshot))
              AppModuleOverviewEntry(
                icon: AppIcons.purchase,
                titleKey: ReturnKeys.title,
                descriptionKey: ReturnKeys.description,
                onOpen: () => context.go(ReturnsRoutes.list.path),
              ),
          ],
        ),
      ],
    );
  }
}
