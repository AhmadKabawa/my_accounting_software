import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

Future<PosVariant?> showPosMatrix(
  BuildContext context,
  PosController c,
  PosVariant current,
) async {
  final product = current.productId;
  if (product == null) return current;
  final variants = await c.repo.catalog(
    c.session!,
    c.basket!.listId,
    '',
    available: false,
    product: product,
    invoiceCurrency: c.basket!.currency,
  );
  if (!context.mounted) return null;
  if (variants.length == 1) return variants.single;
  final colors = variants
      .map((v) => v.json['color_name']?.toString() ?? '')
      .toSet()
      .toList();
  final sizes = variants
      .map((v) => v.json['size_name']?.toString() ?? '')
      .toSet()
      .toList();
  return showDialog<PosVariant>(
    context: context,
    builder: (context) => AlertDialog(
      title: AppText.raw(
        current.title ?? PosKeys.unknownProduct.tr(context: context),
      ),
      content: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: IntrinsicColumnWidth(),
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                children: [
                  const AppText(PosKeys.color),
                  for (final size in sizes)
                    Padding(
                      padding: EdgeInsets.all(context.ui.spacing.xs),
                      child: AppText.raw(
                        size,
                        type: AppTextType.titleSmall,
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
              for (final color in colors)
                TableRow(
                  children: [
                    AppText.raw(color, type: AppTextType.titleMedium),
                    for (final size in sizes)
                      _cell(
                        context,
                        c,
                        variants
                            .where(
                              (v) =>
                                  (v.json['color_name']?.toString() ?? '') ==
                                      color &&
                                  (v.json['size_name']?.toString() ?? '') ==
                                      size,
                            )
                            .toList(),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        AppButton(PosKeys.cancel, onPressed: () => Navigator.pop(context)),
      ],
    ),
  );
}

Widget _cell(BuildContext context, PosController c, List<PosVariant> matches) {
  if (matches.isEmpty) return const SizedBox.shrink();
  final item = matches.first;
  return Padding(
    padding: EdgeInsets.all(context.ui.spacing.xs),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton.raw(
          item.available.toString(),
          onPressed: item.price == null || item.available.sign <= 0
              ? null
              : () => Navigator.pop(context, item),
          size: AppButtonSize.large,
          variant: AppButtonVariant.outlined,
        ),
        if (item.price case final price?)
          posMoney(c, price)
        else
          const AppText(PosKeys.noPrice),
        if (item.available.sign <= 0 && c.can('inventory.view_other_branches'))
          AppButton(
            PosKeys.otherBranches,
            onPressed: () => showOtherBranches(context, c, item),
            variant: AppButtonVariant.text,
          ),
      ],
    ),
  );
}

Future<void> showOtherBranches(
  BuildContext context,
  PosController c,
  PosVariant variant,
) async {
  if (!c.can('inventory.view_other_branches')) return;
  try {
    final result = await c.repo.rows('branch_stock_lookup', {
      'p_variant': variant.id,
      'p_current_branch': c.access.state.selectedBranchId,
    });
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText(PosKeys.otherBranches),
        content: SingleChildScrollView(
          child: Column(
            children: [
              for (final row in result)
                AppText.raw(
                  '${row['branch_name']} · ${row['warehouse_name']} · ${row['quantity_available']}',
                ),
              if (result.isEmpty) const AppText(PosKeys.noResults),
            ],
          ),
        ),
        actions: [
          AppButton(PosKeys.cancel, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  } catch (e) {
    c.report(e);
  }
}
