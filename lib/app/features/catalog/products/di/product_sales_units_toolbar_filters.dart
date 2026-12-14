import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_toolbar_special_filters.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';

abstract final class ProductSalesUnitsToolbarFilters {
static Widget build(
  BuildContext context,
  SalesUnitsViewController controller,
  VariantsSectionState? variants,
  bool canViewCosts,
) {
  final query = controller.state.query;
  final controls = <Widget>[
    if (variants?.colors.isNotEmpty ?? false) ...[
      const AppText(SalesUnitsKeys.filterColor),
      AppChipSelect<String>(
        multiple: false,
        options: [
          for (final color in variants!.colors)
            AppChipOption(value: color.key, label: color.name),
        ],
        selected: query.colorKey == null ? {} : {query.colorKey!},
        onChanged: (selected) {
          if (selected.isEmpty) {
            controller.setColorFilter(null);
            return;
          }
          final color = variants!.colors.firstWhere(
            (option) => option.key == selected.first,
          );
          controller.setColorFilter(
            color.key,
            colorName: color.name,
          );
        },
      ),
    ],
    if (variants?.sizes.isNotEmpty ?? false) ...[
      const AppText(SalesUnitsKeys.filterSize),
      AppChipSelect<int>(
        multiple: false,
        options: [
          for (final size in variants!.sizes)
            AppChipOption(value: size.id, label: size.name),
        ],
        selected: query.sizeId == null ? {} : {query.sizeId!},
        onChanged: (selected) {
          if (selected.isEmpty) {
            controller.setSizeFilter(null);
            return;
          }
          final size = variants!.sizes.firstWhere(
            (option) => option.id == selected.first,
          );
          controller.setSizeFilter(
            size.id,
            sizeName: size.name,
          );
        },
      ),
    ],
    const AppText(SalesUnitsKeys.filterStatus),
    AppChipSelect<SalesUnitsStatusFilter>(
      multiple: false,
      options: [
        AppChipOption(
          value: SalesUnitsStatusFilter.active,
          label: SalesUnitsKeys.statusActive.tr(context: context),
        ),
        AppChipOption(
          value: SalesUnitsStatusFilter.inactive,
          label: SalesUnitsKeys.statusInactive.tr(context: context),
        ),
      ],
      selected: query.status == SalesUnitsStatusFilter.all
          ? {}
          : {query.status},
      onChanged: (selected) => controller.setStatusFilter(
        selected.isEmpty ? SalesUnitsStatusFilter.all : selected.first,
      ),
    ),
  ];
  controls.addAll(
    ProductSalesUnitsToolbarSpecialFilters.build(
      context,
      controller,
      canViewCosts,
    ),
  );
  return Wrap(
    spacing: context.ui.spacing.sm,
    runSpacing: context.ui.spacing.sm,
    children: controls,
  );
}
}
