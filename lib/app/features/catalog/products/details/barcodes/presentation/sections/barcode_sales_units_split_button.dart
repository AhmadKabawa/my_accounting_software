import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';

class BarcodeSalesUnitsSplitButton extends StatelessWidget {
  const BarcodeSalesUnitsSplitButton({
    super.key,
    required this.scope,
    required this.section,
    required this.readOnly,
    required this.onComplete,
    required this.onShowList,
  });

  final ProductDetailsScope scope;
  final ProductBarcodesSection section;
  final bool readOnly;
  final Future<void> Function() onComplete;
  final VoidCallback onShowList;

  int get _missingCount => section.activeVariants
      .where((variant) => !section.hasActivePrimary(variant.id))
      .length;

  @override
  Widget build(BuildContext context) {
    final canManageCatalog = scope.canManage && !readOnly;
    final entries = <AppMenuEntry>[
      if (canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.scanFactoryBarcode,
          icon: AppIcons.scan,
          onSelected: onShowList,
        ),
    ];
    final label = SalesUnitsShellKeys.primaryGenerate.tr(
      context: context,
      namedArgs: {'count': _missingCount.toString()},
    );
    return LayoutBuilder(
      builder: (context, constraints) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: constraints.maxWidth,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: AppSplitButton.raw(
              label,
              icon: AppIcons.scan,
              onPressed: canManageCatalog && _missingCount > 0
                  ? () {
                      onComplete();
                    }
                  : null,
              entries: entries,
              menuTooltipKey: SalesUnitsKeys.addMenuTooltip,
            ),
          ),
        ),
      ),
    );
  }
}
