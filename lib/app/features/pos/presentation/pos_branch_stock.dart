import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_final_models.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';

Future<void> showBranchStock(
  BuildContext context,
  PosController c,
  int id,
  String label, {
  List<PosProductVariant> choices = const [],
}) async {
  var selected = id;
  final branch = c.access.state.selectedBranchId;
  bool allowed() => !c.isClosed &&
      c.access.state.selectedBranchId == branch &&
      c.can('inventory.view_other_branches');
  if (!allowed()) return;
  Future<List<PosJson>> fetch() => c.repo.rows('branch_stock_lookup', {
    'p_variant': selected,
    'p_current_branch': branch,
  });
  var request = fetch();
  await showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: const AppText(PosKeys.otherBranches),
        content: SizedBox(
          width: AppComponentSize.cardWidth.of(context),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText.raw(label, type: AppTextType.titleSmall),
                SizedBox(height: context.ui.spacing.sm),
                if (choices.length > 1)
                  Wrap(
                    spacing: context.ui.spacing.xs,
                    runSpacing: context.ui.spacing.xs,
                    children: [
                      for (final option in choices)
                        AppButton.raw(
                          [
                            option.color,
                            option.size,
                            if (option.color == null && option.size == null)
                              option.barcode ?? option.variantId,
                          ].whereType<Object>().join(' · '),
                          size: AppButtonSize.small,
                          variant: selected == option.variantId
                              ? AppButtonVariant.primary
                              : AppButtonVariant.outlined,
                          onPressed: () {
                            if (!allowed() || selected == option.variantId) return;
                            update(() {
                              selected = option.variantId;
                              request = fetch();
                            });
                          },
                        ),
                    ],
                  ),
                SizedBox(height: context.ui.spacing.xs),
                FutureBuilder<List<PosJson>>(
                  future: request,
                  builder: (context, snapshot) {
                    if (!allowed()) return const AppText(PosKeys.noPermission);
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: AppLoadingIndicator());
                    }
                    if (snapshot.hasError) {
                      return Column(
                        children: [
                          const AppText(PosKeys.error),
                          AppButton(
                            PosKeys.retry,
                            onPressed: () => update(() => request = fetch()),
                          ),
                        ],
                      );
                    }
                    final rows = snapshot.requireData.where(
                      (r) => posDecimal(r['quantity_available']).sign > 0,
                    );
                    if (rows.isEmpty) return const AppText(PosKeys.noOtherStock);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final row in rows)
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: context.ui.spacing.xs,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: AppText.raw(
                                    [row['branch_name'], row['warehouse_name']]
                                        .whereType<String>()
                                        .join(' · '),
                                  ),
                                ),
                                Flexible(
                                  child: AppText.raw(
                                    row['quantity_available'].toString(),
                                    type: AppTextType.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          AppButton(PosKeys.cancel, onPressed: () => Navigator.pop(context)),
        ],
      ),
    ),
  );
}
