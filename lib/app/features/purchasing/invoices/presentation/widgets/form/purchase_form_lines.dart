import 'package:accounting_software/app/core/access/permission.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import '../../../domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../../../domain/purchase_invoice_form.dart';
import '../../../domain/purchase_invoice_reference_repository.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../cubit/purchase_invoice_form_cubit.dart';
import '../../cubit/purchase_invoice_form_state.dart';
import '../../localization/purchase_entry_keys.dart';
import '../purchase_barcode_input.dart';
import 'purchase_entry_dialog.dart';
import 'purchase_basket_product_line.dart';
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

  bool Function() _scopeGuard(AccessCubit accessCubit) {
    final session = PurchaseInvoiceAccess.sessionScope(
      access,
      accessCubit.state.selectedBranchId,
    );
    return () {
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
    };
  }

  Future<void> _open(
    BuildContext context,
    int productId,
    String name, {
    int? scannedVariantId,
  }) async {
    final accessCubit = context.read<AccessCubit>();
    final canScan = _scopeGuard(accessCubit);
    final active = cubit.state;
    if (!canScan() ||
        active is! PurchaseInvoiceFormReady ||
        !active.form.canReenter(productId))
      return;
    final result = await showTransactionDialog<PurchaseInvoiceForm>(
      context,
      (_) => PurchaseEntryDialog(
        form: active.form,
        productId: productId,
        productName: name,
        references: references,
        access: accessCubit,
        canScan: canScan,
        initialVariantId: scannedVariantId,
        warehouses: purchaseWarehousesFor(access, state.form.branchId),
      ),
    );
    if (result != null && canScan()) {
      cubit.change((form) => form.copyWith(lines: result.lines));
    }
  }

  Future<AppKey?> _scan(
    BuildContext context,
    PurchaseVariantOption variant,
  ) async {
    final canScan = _scopeGuard(context.read<AccessCubit>());
    if (!canScan()) return null;
    final product = await references.product(variant.productId);
    if (!context.mounted ||
        !canScan() ||
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return null;
    }
    final active = cubit.state;
    if (active is! PurchaseInvoiceFormReady) return null;
    if (!active.form.canReenter(variant.productId))
      return PurchaseEntryKeys.splitWarehouses;
    return product.fold((failure) => failure.messageKey, (item) {
      _open(context, item.id, item.name, scannedVariantId: variant.id);
      return null;
    });
  }

  Widget catalog(BuildContext context) {
    final form = state.form;
    final accessCubit = context.read<AccessCubit>();
    final canScan = _scopeGuard(accessCubit);
    final ids = {for (final line in form.lines) line.productId};
    return PurchaseProductPicker(
      references: references,
      enabled: _enabled && form.currency != null,
      needsCurrency: form.currency == null,
      inInvoice: ids,
      split: {for (final id in ids) if (!form.canReenter(id)) id},
      onCreate: _enabled && accessCubit.can(const Permission('catalog.manage'))
          ? onCreateProduct
          : null,
      onSelected: (product) => _open(context, product.id, product.name),
      scanner: sl.isRegistered<ScanService>()
          ? PurchaseBarcodeInput(
              access: accessCubit,
              references: references,
              canScan: () => _enabled && form.currency != null && canScan(),
              onPendingChanged: (_) {},
              onVariant: (variant) => _scan(context, variant),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final form = state.form;
    final groups = <Object, List<PurchaseFormLine>>{};
    for (final line in form.lines) {
      final key = line.productId > 0 ? line.productId : line;
      groups.putIfAbsent(key, () => []).add(line);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        const AppText(
          PurchaseEntryKeys.basket,
          type: AppTextType.titleMedium,
        ),
        if (groups.isEmpty)
          const AppEmptyState(
            compact: true,
            icon: AppIcons.purchase,
            titleKey: PurchaseEntryKeys.noLinesTitle,
            descriptionKey: PurchaseEntryKeys.noLinesDescription,
          ),
        for (final group in groups.entries)
          PurchaseBasketProductLine(
            key: ValueKey(group.key),
            lines: group.value,
            warehouseNames: {for (final w in access.warehouses) w.id: w.name},
            currency: form.currency,
            enabled: _enabled,
            onEdit: form.canReenter(group.value.first.productId)
                ? () => _open(
                    context,
                    group.value.first.productId,
                    group.value.first.productName,
                  )
                : null,
            onRemoveProduct: () => cubit.change(
              (current) => current.removeProduct(group.value.first.productId),
            ),
            onRemoveLine: (line) =>
                cubit.change((current) => current.removeLine(line)),
          ),
      ],
    );
  }
}
