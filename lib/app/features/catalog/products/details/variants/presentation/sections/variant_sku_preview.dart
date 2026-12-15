import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_bulk_action_bar/bulk_action_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/filters/sales_units_variant_filters.dart';
import '../../domain/variants_repository.dart';
import '../cubit/variant_draft.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';
import 'variant_matrix_panel.dart';
import 'variant_row_card.dart';
import 'variant_row_labels.dart';
import 'variant_sku_status_label.dart';

part 'variant_sku_preview_editor.part.dart';
part 'variant_sku_preview_sales_units.part.dart';
part 'variant_sku_preview_sales_units_table.part.dart';
class VariantsBlock extends StatelessWidget {
  const VariantsBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final productId = scope.productId;
    if (productId == null) return const AppText(ProductVariantsKeys.unavailable);
    final section = scope.ensure(ProductSectionKey.variants, () {
      final cubit = VariantsSectionCubit(
        productId: productId,
        repository: sl<VariantsRepository>(),
        scope: scope,
        previewSnapshots: context.read<ProductPreviewSnapshotStore>(),
        storage: sl.isRegistered<StorageService>() ? sl<StorageService>() : null,
      );
      unawaited(cubit.load());
      return cubit;
    }) as VariantsSectionCubit;

    return BlocProvider.value(
      value: section,
      child: _VariantsContent(
        cubit: section,
        scope: scope,
        canManage: scope.canManage && !scope.readOnly,
      ),
    );
  }
}

class _VariantsContent extends StatefulWidget {
  const _VariantsContent({
    required this.cubit,
    required this.scope,
    required this.canManage,
  });
  final VariantsSectionCubit cubit;
  final ProductDetailsScope scope;
  final bool canManage;

  @override
  State<_VariantsContent> createState() => _VariantsContentState();
}

class _VariantsContentState extends State<_VariantsContent> {
  AppViewMode _viewMode = AppViewMode.grid;

  void _openRowEditorTracked(
    BuildContext context,
    String rowKey,
    bool canManage,
  ) {
    unawaited(_openRowEditor(context, rowKey, canManage));
  }

  void _setViewMode(AppViewMode mode) {
    setState(() => _viewMode = mode);
    widget.scope.salesUnitsViewController?.setViewMode(mode);
  }

  @override
  Widget build(BuildContext context) => _buildWithSalesUnitsQuery(context);

}
