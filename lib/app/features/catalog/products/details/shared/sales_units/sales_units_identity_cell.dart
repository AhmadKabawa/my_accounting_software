import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'sales_units_table_row.dart';

class SalesUnitsIdentityCell<T> extends StatelessWidget {
  const SalesUnitsIdentityCell({super.key, required this.row});

  final SalesUnitsTableRow<T> row;

  Color? _swatchColor(String? value) {
    final raw = value?.trim().replaceFirst('#', '');
    if (raw == null || (raw.length != 6 && raw.length != 8)) return null;
    final parsed = int.tryParse(raw, radix: 16);
    if (parsed == null) return null;
    return Color(raw.length == 6 ? 0xFF000000 | parsed : parsed);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final swatch = _swatchColor(row.swatchHex);
    final name = [
      row.colorName,
      row.sizeName,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');
    final sku = row.sku ?? '';
    return Row(
      children: [
        Container(
          width: context.ui.spacing.sm,
          height: context.ui.spacing.sm,
          decoration: BoxDecoration(
            color: row.isActive ? scheme.primary : scheme.outline,
            shape: BoxShape.circle,
          ),
        ),
        if (swatch != null) ...[
          SizedBox(width: context.ui.spacing.xs),
          Container(
            width: context.ui.spacing.md,
            height: context.ui.spacing.md,
            decoration: BoxDecoration(
              color: swatch,
              shape: BoxShape.circle,
              border: Border.all(color: scheme.outlineVariant),
            ),
          ),
        ],
        SizedBox(width: context.ui.spacing.sm),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.raw(
                name.isNotEmpty ? name : row.variantName ?? row.identityLabel,
                type: SalesUnitsTextStyles.cellTitle,
                maxLines: 1,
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
