import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/routing/products_routes.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import '../../domain/purchase_invoice_reference_repository.dart';
import '../cubit/purchase_invoice_form_cubit.dart';
import '../cubit/purchase_invoice_form_state.dart';
import '../localization/purchase_entry_keys.dart';
import '../localization/purchasing_invoice_keys.dart';
import '../routing/purchase_invoices_routes.dart';
import '../widgets/form/purchase_form_header.dart';
import '../widgets/form/purchase_form_lines.dart';

/// New invoice ([id] null) or edit of a saved draft. Posting happens on the
/// details screen, after the draft was saved.
class PurchaseInvoiceFormScreen extends StatelessWidget {
  const PurchaseInvoiceFormScreen({super.key, this.id});

  final int? id;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>().state;
    final snapshot = access.isReady ? access.snapshot : null;
    if (snapshot == null) {
      return const AppPageBody(child: Center(child: AppLoadingIndicator()));
    }
    return BlocProvider(
      key: ValueKey((id, snapshot)),
      create: (_) => sl<PurchaseInvoiceFormCubit>()..start(id),
      child: BlocBuilder<PurchaseInvoiceFormCubit, PurchaseInvoiceFormState>(
        builder: (context, state) {
          final cubit = context.read<PurchaseInvoiceFormCubit>();
          return switch (state) {
            PurchaseInvoiceFormLoading() => const AppPageBody(
              child: Center(child: AppLoadingIndicator()),
            ),
            PurchaseInvoiceFormUnavailable(:final messageKey) => AppPageBody(
              child: InlineBanner(
                messageKey: messageKey,
                variant: InlineBannerVariant.error,
              ),
            ),
            PurchaseInvoiceFormReady() => FormPageTemplate(
              titleKey: id == null
                  ? PurchaseEntryKeys.newInvoice
                  : PurchaseEntryKeys.editInvoice,
              saveLabelKey: PurchasingInvoiceKeys.saveDraft,
              saving: state.saving,
              saveEnabled: state.canSave,
              dirty: state.dirty,
              onSave: () => _save(context, cubit),
              onCancel: () => _leave(context, state),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: context.ui.spacing.md,
                children: [
                  if (state.messageKey case final messageKey?)
                    InlineBanner(
                      messageKey: messageKey,
                      variant: InlineBannerVariant.error,
                    ),
                  if (id == null)
                    Wrap(
                      spacing: context.ui.spacing.sm,
                      runSpacing: context.ui.spacing.xs,
                      children: [
                        AppButton(
                          PurchaseEntryKeys.newSupplier,
                          icon: AppIcons.add,
                          variant: AppButtonVariant.text,
                          onPressed: () => _create(
                            context,
                            cubit,
                            PartiesRoutes.newSupplier.path,
                          ),
                        ),
                        AppButton(
                          PurchaseEntryKeys.newProduct,
                          icon: AppIcons.add,
                          variant: AppButtonVariant.text,
                          onPressed: () => _create(
                            context,
                            cubit,
                            '${ProductsRoutes.newProduct.path}?quick=1',
                          ),
                        ),
                      ],
                    ),
                  PurchaseFormHeader(
                    state: state,
                    cubit: cubit,
                    references: sl<PurchaseInvoiceReferenceRepository>(),
                    access: snapshot,
                  ),
                  PurchaseFormLines(
                    state: state,
                    cubit: cubit,
                    references: sl<PurchaseInvoiceReferenceRepository>(),
                    access: snapshot,
                  ),
                  if (!state.canSave && !state.saving && !state.blocked)
                    const InlineBanner(
                      messageKey: PurchaseEntryKeys.incompleteForm,
                    ),
                ],
              ),
            ),
          };
        },
      ),
    );
  }

  Future<void> _save(
    BuildContext context,
    PurchaseInvoiceFormCubit cubit,
  ) async {
    final savedId = await cubit.save();
    if (savedId == null) return;
    // Let the template drop its unsaved-changes guard before navigating.
    await WidgetsBinding.instance.endOfFrame;
    if (context.mounted) context.go(PurchaseInvoicesRoutes.detailPath(savedId));
  }

  Future<void> _leave(
    BuildContext context,
    PurchaseInvoiceFormReady state,
  ) async {
    if (state.dirty &&
        !await showConfirmDialog(
          context,
          titleKey: CommonKeys.cancel,
          messageKey: TemplateKeys.unsavedChanges,
          severity: ConfirmDialogSeverity.warning,
        )) {
      return;
    }
    if (!context.mounted) return;
    final invoiceId = id;
    context.go(
      invoiceId == null
          ? PurchaseInvoicesRoutes.list.path
          : PurchaseInvoicesRoutes.detailPath(invoiceId),
    );
  }

  Future<void> _create(
    BuildContext context,
    PurchaseInvoiceFormCubit cubit,
    String location,
  ) async {
    if (!cubit.stashNew()) return;
    await WidgetsBinding.instance.endOfFrame;
    if (context.mounted) context.go(location);
  }
}
