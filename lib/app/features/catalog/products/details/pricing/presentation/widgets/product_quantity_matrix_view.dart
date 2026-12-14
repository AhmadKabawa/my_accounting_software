import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/matrix_models.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';

class ProductQuantityMatrixView extends StatefulWidget {
  const ProductQuantityMatrixView({
    super.key,
    required this.rows,
    required this.unavailableLabel,
  });

  final List<ProductVariantPricing> rows;
  final String unavailableLabel;

  @override
  State<ProductQuantityMatrixView> createState() =>
      _ProductQuantityMatrixViewState();
}

class _ProductQuantityMatrixViewState extends State<ProductQuantityMatrixView> {
  late MatrixController _controller;

  @override
  void initState() {
    super.initState();
    _controller = _createController();
  }

  @override
  void didUpdateWidget(covariant ProductQuantityMatrixView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.rows, widget.rows) ||
        oldWidget.unavailableLabel != widget.unavailableLabel) {
      _controller.dispose();
      _controller = _createController();
    }
  }

  MatrixController _createController() {
    final colors = <String>[];
    final sizes = <String>[];
    for (final row in widget.rows) {
      final color = row.colorName?.trim().isNotEmpty == true
          ? row.colorName!.trim()
          : widget.unavailableLabel;
      final size = row.sizeName?.trim().isNotEmpty == true
          ? row.sizeName!.trim()
          : widget.unavailableLabel;
      if (!colors.contains(color)) colors.add(color);
      if (!sizes.contains(size)) sizes.add(size);
    }
    return MatrixController(
      rows: [
        for (var index = 0; index < colors.length; index++)
          MatrixAxisItem(id: 'color:$index', label: colors[index]),
      ],
      columns: [
        for (var index = 0; index < sizes.length; index++)
          MatrixAxisItem(id: 'size:$index', label: sizes[index]),
      ],
      layers: const [
        MatrixLayer(
          id: 'quantity',
          labelKey: SalesUnitsKeys.availableQtyColumn,
          kind: MatrixValueKind.text,
          readOnly: true,
        ),
      ],
      initialValues: {
        'quantity': {
          for (final row in widget.rows)
            MatrixCellKey(
              'color:${colors.indexOf(
                row.colorName?.trim().isNotEmpty == true
                    ? row.colorName!.trim()
                    : widget.unavailableLabel,
              )}',
              'size:${sizes.indexOf(
                row.sizeName?.trim().isNotEmpty == true
                    ? row.sizeName!.trim()
                    : widget.unavailableLabel,
              )}',
            ): row.quantityOnHand == null
                ? MatrixCellValue.empty
                : MatrixCellValue(row.quantityOnHand!, MatrixSource.auto),
        },
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppMatrixEditor(
    controller: _controller,
    readOnly: true,
    showToolbar: false,
    showAxisMenus: false,
  );
}


class ProductQuantityMatrixSection extends StatelessWidget {
  const ProductQuantityMatrixSection({
    super.key,
    required this.rows,
    required this.unavailableLabel,
  });

  final List<ProductVariantPricing> rows;
  final String unavailableLabel;

  @override
  Widget build(BuildContext context) => AppCollapsible(
    header: const AppText(
      SalesUnitsKeys.viewMatrix,
      type: AppTextType.titleSmall,
    ),
    initiallyExpanded: true,
    child: ProductQuantityMatrixView(
      rows: rows,
      unavailableLabel: unavailableLabel,
    ),
  );
}
