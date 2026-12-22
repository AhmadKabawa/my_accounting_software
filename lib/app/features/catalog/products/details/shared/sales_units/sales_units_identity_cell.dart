import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'sales_units_table_row.dart';

class SalesUnitsIdentityCell<T> extends StatelessWidget {
  const SalesUnitsIdentityCell({super.key, required this.row});

  final SalesUnitsTableRow<T> row;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = [
      row.colorName,
      row.sizeName,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');
    final sku = row.sku ?? '';
    return Row(
      children: [
        if (row.swatchHex != null) AppColorSwatch(hex: row.swatchHex),
        SizedBox(width: context.ui.spacing.sm),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: context.ui.spacing.xs,
            children: [
              AppText.raw(
                name.isNotEmpty ? name : row.variantName ?? row.identityLabel,
                type: SalesUnitsTextStyles.cellTitle,
                maxLines: 1,
              ),
              AppText(
                row.isActive
                    ? SalesUnitsKeys.activeVariant
                    : SalesUnitsKeys.inactiveVariant,
                type: SalesUnitsTextStyles.secondary,
              ),
              if (row.isDefault)
                const AppText(
                  SalesUnitsKeys.defaultColumn,
                  type: SalesUnitsTextStyles.secondary,
                ),
              if (sku.isNotEmpty)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppText.raw(
                    sku,
                    type: SalesUnitsTextStyles.secondary,
                    color: scheme.onSurfaceVariant,
                    maxLines: 1,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
