import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/purchase_invoices_list_config.dart';

class PurchaseInvoicesScreen extends StatelessWidget {
  const PurchaseInvoicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>().state;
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

