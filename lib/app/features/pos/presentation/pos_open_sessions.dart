import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_shift_balances.dart';

class PosOpenSessions extends StatelessWidget {
  const PosOpenSessions({
    super.key,
    required this.c,
    required this.sessions,
    required this.user,
    required this.onClose,
  });
  final PosController c;
  final List<PosShiftSession> sessions;
  final Object? user;
  final ValueChanged<PosShiftSession> onClose;

  String _openedAt(BuildContext context, DateTime? value) {
    if (value == null) return '';
    final local = value.toLocal();
    final labels = MaterialLocalizations.of(context);
    final date = labels.formatMediumDate(local);
    final time = labels.formatTimeOfDay(TimeOfDay.fromDateTime(local));
    return '$date · $time';
  }

  Widget _sectionTitle(BuildContext context, AppKey title) => Padding(
    padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
    child: AppText(title, type: AppTextType.titleLarge),
  );
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(context, PosKeys.openSessions),
        for (final session in sessions) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText.raw(
                  session.terminalName,
                  type: AppTextType.titleMedium,
                ),
                context.ui.spacing.gap(AppSpacing.xs),
                AppText.raw(
                  _openedAt(context, session.openedAt),
                  type: AppTextType.bodySmall,
                ),
                context.ui.spacing.gap(AppSpacing.smMd),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: context.ui.spacing.sm,
                  runSpacing: context.ui.spacing.sm,
                  children: [
                    if (session.cashierUserId == user &&
                        c.allowed &&
                        c.can('sales.create'))
                      AppButton(
                        PosKeys.resume,
                        onPressed: c.busy ? null : () => c.select(session),
                        size: AppButtonSize.large,
                      ),
                    if (c.canViewShiftBalances(session))
                      AppButton(
                        PosKeys.shiftBalances,
                        onPressed: c.busy
                            ? null
                            : () => showDialog<void>(
                                context: context,
                                builder: (_) => PosShiftBalances(
                                  controller: c,
                                  session: session,
                                ),
                              ),
                        variant: AppButtonVariant.outlined,
                      ),
                    if (c.can('reconcile.cash'))
                      AppButton(
                        PosKeys.close,
                        onPressed: c.busy ? null : () => onClose(session),
                        variant: AppButtonVariant.outlined,
                        size: AppButtonSize.large,
                      ),
                  ],
                ),
              ],
            ),
          ),
          context.ui.spacing.gap(AppSpacing.sm),
        ],
      ],
    );
  }
}
