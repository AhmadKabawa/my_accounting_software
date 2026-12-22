import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_variant_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_text_styles.dart';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_controller.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/actions/variant_control_panel_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/columns/variants_barcode_quantity_column_sets.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/filters/sales_units_variant_filters.dart';
import '../cubit/ensure_variants_section.dart';
import '../cubit/variant_draft.dart';
import '../cubit/variants_section_cubit.dart';
import '../cubit/variants_section_state.dart';
import '../localization/variants_keys.dart';
import 'variant_row_card.dart';
import 'variant_row_labels.dart';
import 'variant_matrix_panel.dart';
import '../logic/variant_combination_calculator.dart';

part 'variant_sku_preview_editor.part.dart';
part 'variant_sku_preview_sales_units.part.dart';
part 'variant_sku_preview_sales_units_table.part.dart';

class VariantsBlock extends StatelessWidget {
  const VariantsBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    if (scope.productId == null) {
      return const AppText(ProductVariantsKeys.unavailable);
    }
    final section = ensureVariantsSection(context, scope);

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
  final _fallbackView = SalesUnitsViewController();
  late final _fallbackTable = SalesUnitsTableController(
    viewController: _fallbackView,
  );
  bool _dismissMissingCombinationsForSession = false;
  void _dismissMissingCombinations() {
    setState(() => _dismissMissingCombinationsForSession = true);
  }

  void _openRowEditorTracked(
    BuildContext context,
    String rowKey,
    bool canManage,
  ) {
    _openRowEditor(context, rowKey, canManage);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.scope.salesUnitsViewController;
    if (controller != null && widget.canManage) {
      final needsHeaderRefresh =
          widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.variants] == null;
      widget.scope.salesUnitsPanelOpeners[SalesUnitsTab.variants] = (action) {
        openVariantsControlPanel(
          scope: widget.scope,
          controller: controller,
          cubit: widget.cubit,
          action: action,
        );
      };
      widget.scope.openSalesUnitsAdd = () => openVariantsControlPanel(
        scope: widget.scope,
        controller: controller,
        cubit: widget.cubit,
        mode: SalesUnitsPanelMode.add,
      );
      if (needsHeaderRefresh) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.scope.salesUnitsPanelOpenersRevision.value++;
        });
      }
    }
    return _buildWithSalesUnitsQuery(context);
  }

  @override
  void dispose() {
    _fallbackTable.dispose();
    _fallbackView.dispose();
    widget.scope.openSalesUnitsAdd = null;
    widget.scope.salesUnitsPanelOpeners.remove(SalesUnitsTab.variants);
    super.dispose();
  }
}
