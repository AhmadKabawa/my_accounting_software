import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/purchase_invoices_list_config.dart';

class PurchaseInvoicesScreen extends StatelessWidget {
  const PurchaseInvoicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accessCubit = context.watch<AccessCubit>();
    final access = accessCubit.state;
    if (access.status == AccessStatus.loading ||
        access.status == AccessStatus.initial) {
      return const AppPageBody(child: AppSkeleton.card());
    }
    if (access.status == AccessStatus.failure) {
      return AppPageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: context.ui.spacing.md,
          children: [
            const InlineBanner(
              messageKey: PurchasingInvoiceKeys.listAccessLoadFailed,
              variant: InlineBannerVariant.error,
            ),
            AppButton(CommonKeys.retry, onPressed: accessCubit.retry),
          ],
        ),
      );
    }
    if (!access.isReady ||
        !PurchaseInvoiceAccess.can(
          access.snapshot,
          PurchaseInvoiceAccess.viewPermission,
        ) ||
        access.snapshot!.viewableBranches.isEmpty) {
      return const AppPageBody(
        child: InlineBanner(
          messageKey: ErrorKeys.permission,
          variant: InlineBannerVariant.error,
        ),
      );
    }
    return CrudListScreen(
      key: ValueKey(access.snapshot),
      config: purchaseInvoicesListConfig,
    );
  }
}

