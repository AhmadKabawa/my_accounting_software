import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosHeldCard extends StatelessWidget {
  const PosHeldCard({
    super.key,
    required this.controller,
    required this.row,
    required this.busy,
    required this.onResume,
    required this.onDelete,
  });

  final PosController controller;
  final PosHeldDraft row;
  final bool busy;
  final VoidCallback onResume;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final customer = row.customerName;
    final heading = (customer == null || customer.isEmpty)
        ? row.invoiceNumber
        : '${row.invoiceNumber} · $customer';
    return AppCard(
      padding: AppSpacing.sm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppText.raw(heading, type: AppTextType.titleMedium),
              ),
              SizedBox(width: context.ui.spacing.sm),
              posMoney(
                controller,
                Money.fromRaw(row.totalAmount, row.currencyId),
              ),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.xs),
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              AppDateText(
                value: DateTime.tryParse(
                  row.updatedAt?.toIso8601String() ?? '',
                ),
              ),
              AppText.raw(
                '${PosKeys.quantity.tr(context: context)}: ${row.pieceCount}',
                type: AppTextType.bodySmall,
                color: muted,
              ),
            ],
          ),
          context.ui.spacing.gap(AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              AppButton(
                PosKeys.delete,
                icon: AppIcons.delete,
                onPressed: busy ? null : onDelete,
                variant: AppButtonVariant.outlined,
              ),
              AppButton(
                PosKeys.resume,
                icon: AppIcons.check,
                onPressed: busy ? null : onResume,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
