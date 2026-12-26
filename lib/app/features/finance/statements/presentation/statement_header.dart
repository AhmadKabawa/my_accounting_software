import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import '../domain/party_statement.dart';
import 'statement_keys.dart';

class StatementHeader extends StatelessWidget {
  const StatementHeader({
    super.key,
    required this.party,
    required this.access,
    this.onChanged,
    this.currencyId,
  });
  final StatementParty party;
  final AccessCubit access;
  final VoidCallback? onChanged;
  final int? currencyId;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(party.name, type: AppTextType.titleMedium),
        Wrap(
          spacing: context.ui.spacing.sm,
          children: [
            if (party.customer) const AppText(StatementKeys.customer),
            if (party.supplier) const AppText(StatementKeys.supplier),
            if (party.employee) const AppText(StatementKeys.employee),
            if (party.phone != null) AppText.raw(party.phone!),
          ],
        ),
        if (FinanceRoutes.paymentBranch(access) != null ||
            FinanceRoutes.canAdjust(access))
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.sm,
            children: [
              if (party.customer && FinanceRoutes.paymentBranch(access) != null)
                AppButton(
                  StatementKeys.collect,
                  onPressed: () => _payment(context, true),
                ),
              if (party.supplier && FinanceRoutes.paymentBranch(access) != null)
                AppButton(
                  StatementKeys.pay,
                  onPressed: () => _payment(context, false),
                ),
              if (FinanceRoutes.canAdjust(access))
                AppButton(
                  StatementKeys.adjust,
                  onPressed: () async {
                    final changed = await FinanceRoutes.launchAdjustment(
                      context,
                      access,
                      partyId: party.id,
                      currencyId: currencyId,
                    );
                    if (context.mounted && changed == true) onChanged?.call();
                  },
                ),
            ],
          ),
      ],
    ),
  );

  Future<void> _payment(BuildContext context, bool customer) async {
    await FinanceRoutes.launchPayment(
      context,
      customer: customer,
      partyId: party.id,
    );
    if (context.mounted) onChanged?.call();
  }
}
