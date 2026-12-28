import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import '../../../domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import '../../../domain/purchase_invoice_form.dart';
import '../../../domain/purchase_invoice_reference_repository.dart';
import '../../cubit/purchase_invoice_form_cubit.dart';
import '../../cubit/purchase_invoice_form_state.dart';
import '../../localization/purchase_entry_keys.dart';
import '../../localization/purchasing_invoice_keys.dart';
import '../purchase_invoice_values.dart';
import 'purchase_entry_dialog.dart';
import 'purchase_warehouses.dart';
import 'purchase_product_picker.dart';

/// Add-product entry point, one card per product, and the running totals.
class PurchaseFormLines extends StatelessWidget {
  const PurchaseFormLines({
    super.key,
    required this.state,
    required this.cubit,
    required this.references,
    required this.access,
    this.onCreateProduct,
  });

  final PurchaseInvoiceFormReady state;
  final PurchaseInvoiceFormCubit cubit;
  final PurchaseInvoiceReferenceRepository references;
  final AccessSnapshot access;

  /// Leaves for the product screen; null when the invoice cannot be kept.
  final VoidCallback? onCreateProduct;

  bool get _enabled => !state.saving && !state.blocked;

  Future<void> _open(BuildContext context, int productId, String name) async {
    final accessCubit = context.read<AccessCubit>();
    final session = PurchaseInvoiceAccess.sessionScope(
      access,
      accessCubit.state.selectedBranchId,
    );
    bool canScan() {
      final current = accessCubit.state;
      final active = cubit.state;
      return !cubit.isClosed &&
          current.isReady &&
          PurchaseInvoiceAccess.sessionScope(
                current.snapshot!,
                current.selectedBranchId,
              ) ==
              session &&
          active is PurchaseInvoiceFormReady &&
          !active.saving &&
          !active.blocked &&
          active.form.branchId == state.form.branchId &&
          active.form.warehouseId == state.form.warehouseId &&
          active.form.currency?.id == state.form.currency?.id;
    }

    final result = await showAppFormDialog<PurchaseInvoiceForm>(
      context,
      (_) => PurchaseEntryDialog(
        form: state.form,
        productId: productId,
        productName: name,
        references: references,
        access: accessCubit,
        canScan: canScan,
        warehouses: purchaseWarehousesFor(access, state.form.branchId),
      ),
    );
    if (result != null && canScan()) {
      cubit.change((form) => form.copyWith(lines: result.lines));
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = state.form;
    final groups = <Object, List<PurchaseFormLine>>{};
    for (final line in form.lines) {
      final key = line.productId > 0 ? line.productId : line;
      groups.putIfAbsent(key, () => []).add(line);
    }
    final total = form.previewTotal;
    final base = state.baseCurrency;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        const AppText(
          PurchaseEntryKeys.productsSection,
          type: AppTextType.titleMedium,
        ),
        PurchaseProductPicker(
          references: references,
          enabled: _enabled && form.currency != null,
          onCreate: onCreateProduct,
          onSelected: (product) {
            if (form.lines.any((line) => line.productId == product.id) &&
                !form.canReenter(product.id)) {
              return;
            }
            _open(context, product.id, product.name);
          },
        ),
        if (groups.isEmpty)
          const AppEmptyState(
            compact: true,
            icon: AppIcons.purchase,
            titleKey: PurchaseEntryKeys.noLinesTitle,
            descriptionKey: PurchaseEntryKeys.noLinesDescription,
          ),
        for (final group in groups.entries) _productCard(context, group.value),
        if (form.lines.isNotEmpty)
          StickySummaryBar(
            items: [
              StickySummaryItem(
                label: PurchaseEntryKeys.linesCount,
                value: AppText.raw('${form.lines.length}'),
              ),
              StickySummaryItem(
                label: PurchaseEntryKeys.totalQuantity,
                value: AppText.raw('${form.totalQuantity}'),
              ),
              if (total != null)
                StickySummaryItem(
                  label: PurchasingInvoiceKeys.total,
                  value: PurchaseAmountText(total, form.currency),
                ),
              if (base != null && !state.isBaseCurrency)
                if (form.previewBaseTotal(base) case final baseTotal?)
                  StickySummaryItem(
                    label: PurchaseEntryKeys.estimatedBaseTotal,
                    value: PurchaseAmountText(baseTotal, base),
                  ),
            ],
          ),
      ],
    );
  }

  Widget _productCard(BuildContext context, List<PurchaseFormLine> lines) {
    final first = lines.first;
    final warehouses = {for (final w in access.warehouses) w.id: w.name};
    final currency = state.form.currency;
    final reenter = state.form.canReenter(first.productId);
    return AppCard(
      key: ValueKey(first.productId > 0 ? first.productId : first.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          AppText.raw(first.productName, type: AppTextType.titleSmall),
          if (first.productId > 0 && !reenter)
            const AppText(
              PurchaseEntryKeys.splitWarehouses,
              type: AppTextType.bodySmall,
            ),
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              if (reenter)
                AppButton(
                  PurchaseEntryKeys.editProduct,
                  icon: AppIcons.edit,
                  variant: AppButtonVariant.outlined,
                  onPressed: _enabled
                      ? () => _open(context, first.productId, first.productName)
                      : null,
                ),
              if (first.productId > 0)
                AppButton(
                  PurchaseEntryKeys.removeProduct,
                  icon: AppIcons.delete,
                  variant: AppButtonVariant.text,
                  onPressed: _enabled
                      ? () => cubit.change(
                          (form) => form.removeProduct(first.productId),
                        )
                      : null,
                ),
            ],
          ),
          AppCollapsible(
            initiallyExpanded: lines.length <= 6,
            header: AppText.raw(
              '${PurchaseEntryKeys.linesCount.tr(context: context)}: '
              '${lines.length}',
            ),
            child: Column(
              children: [
                for (final line in lines)
                  Row(
                    spacing: context.ui.spacing.sm,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText.raw(
                              '${line.variantLabel} · '
                              '${warehouses[line.warehouseId] ?? line.warehouseId}',
                            ),
                            Wrap(
                              spacing: context.ui.spacing.xs,
                              children: [
                                AppText.raw('${line.quantity} ×'),
                                if (line.needsCost)
                                  const AppText(CommonKeys.noValue)
                                else if (currency != null)
                                  PurchaseAmountText(
                                    Money(line.unitCost, currency.id),
                                    currency,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (line.needsCost)
                        const AppText(CommonKeys.noValue)
                      else if (currency != null)
                        PurchaseAmountText(
                          Money(line.quantity * line.unitCost, currency.id),
                          currency,
                        ),
                      AppIconButton(
                        AppIcons.close,
                        tooltipKey: PurchaseEntryKeys.removeLine,
                        onPressed: _enabled
                            ? () => cubit.change((f) => f.removeLine(line))
                            : null,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
