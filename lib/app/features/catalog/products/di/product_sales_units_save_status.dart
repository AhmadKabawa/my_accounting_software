import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';

class ProductSalesUnitsSaveStatus extends StatelessWidget {
  const ProductSalesUnitsSaveStatus({super.key, required this.coordinator});

  final ProductDraftCoordinatorCubit coordinator;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
        bloc: coordinator,
        builder: (context, state) {
          final key = switch (state.status.name) {
            'saving' => SalesUnitsKeys.saveSaving,
            'error' => SalesUnitsKeys.saveFailed,
            _ when state.dirtyCount > 0 => SalesUnitsKeys.savePending,
            _ => SalesUnitsKeys.saveComplete,
          };
          return AppText(
            key,
            type: AppTextType.bodySmall,
            color: state.status.name == 'error'
                ? context.ui.theme.colors.error
                : context.ui.theme.colors.onSurfaceVariant,
          );
        },
      );
}
