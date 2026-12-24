import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_supplier_lookup_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';

class PurchaseSupplierFilterField extends StatelessWidget {
  const PurchaseSupplierFilterField({
    super.key,
    required this.supplierId,
    required this.supplierName,
    required this.onChanged,
  });

  final int? supplierId;
  final String? supplierName;
  final ValueChanged<PurchaseSupplierOption?> onChanged;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PurchaseSupplierLookupCubit>()..load(),
    child: BlocBuilder<
      PurchaseSupplierLookupCubit,
      PurchaseSupplierLookupState
    >(
      builder: (context, state) {
        final cubit = context.read<PurchaseSupplierLookupCubit>();
        final source = EntityPickerSource<int>(
          canRead: cubit.canRead,
          options: [
            for (final supplier in state.items)
              AppEntityOption(
                value: supplier.id,
                label: supplier.name,
              ),
          ],
          isLoading: state.loading,
          loadError: state.failure?.messageKey.tr(context: context),
          onRetry: () => cubit.load(),
          hasMore: state.hasMore,
          onLoadMore: () => cubit.load(append: true),
          onSearchChanged: cubit.search,
          unknownItemLabel: supplierId == null
              ? null
              : supplierName ?? supplierId.toString(),
        );

        return CoreEntityPickerField<int>.fromSource(
          label: PurchasingInvoiceKeys.supplier.tr(context: context),
          source: source,
          selected: supplierId == null ? const [] : [supplierId!],
          onChanged: (values) {
            if (values.isEmpty) {
              onChanged(null);
              return;
            }
            final selected = state.items
                .where((supplier) => supplier.id == values.single)
                .firstOrNull;
            if (selected != null) onChanged(selected);
          },
        );
      },
    ),
  );
}
