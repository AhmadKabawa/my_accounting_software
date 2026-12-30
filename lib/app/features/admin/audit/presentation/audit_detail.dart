import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import './audit_keys.dart';
import './audit_list_cubit.dart';
import '../domain/audit.dart';

Future<void> openAudit(
  BuildContext context,
  AuditListCubit list,
  AuditRecord row,
) async {
  if (!list.allowed) return;
  await showAppFormDialog<bool>(
    context,
    (_) => BlocBuilder<AccessCubit, AccessState>(
      bloc: list.access,
      builder: (context, _) => AppFormDialog(
        titleKey: AuditKeys.title,
        requireDirtyToSave: false,
        saveLabelKey: AuditKeys.close,
        onSave: () async {
          Navigator.of(context).pop();
        },
        child: list.allowed ? AuditDiff(row) : const SizedBox.shrink(),
      ),
    ),
  );
}

class AuditDiff extends StatelessWidget {
  const AuditDiff(this.row, {super.key});
  final AuditRecord row;
  @override
  Widget build(BuildContext context) {
    final changes = row.changes;
    final gap = context.ui.spacing.sm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        AppText.raw(row.label),
        AppText(AuditKeys.kindLabel(row.kind)),
        AppDateText(value: row.date),
        const AppText(AuditKeys.value),
        AppText.raw(row.summary),
        const AppText(AuditKeys.reason),
        AppText.raw(row.reason ?? '—'),
        if (changes.isEmpty) const AppText(AuditKeys.noChanges),
        for (final change in changes)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: gap,
              children: [
                AppText.raw(change.$1, type: AppTextType.titleSmall),
                const AppText(AuditKeys.before),
                AppText.raw(change.$2),
                const AppText(AuditKeys.after),
                AppText.raw(change.$3),
              ],
            ),
          ),
      ],
    );
  }
}
