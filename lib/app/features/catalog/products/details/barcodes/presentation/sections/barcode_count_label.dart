import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';

class BarcodeCountLabel extends StatelessWidget {
  const BarcodeCountLabel({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => AppText.raw(
    SalesUnitsKeys.barcodeCountValue.tr(
      context: context,
      namedArgs: {'count': count.toString()},
    ),
    type: AppTextType.bodySmall,
    color: context.ui.theme.colors.onSurfaceVariant,
  );
}
