import 'package:flutter/material.dart';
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
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: row.isActive ? scheme.primary : scheme.outline,
            shape: BoxShape.circle,
          ),
        ),
        if (swatch != null) ...[
          const SizedBox(width: 6),
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: swatch,
              shape: BoxShape.circle,
              border: Border.all(color: scheme.outlineVariant),
            ),
          ),
        ],
        const SizedBox(width: 8),
        Expanded(
          child: AppText.raw(
            row.identityLabel,
            type: AppTextType.bodyMedium,
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}
