import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'statement_data_section.dart';
import 'statement_keys.dart';
import 'statement_list_cubit.dart';
import 'statement_totals.dart';
import 'statement_advance_dialog.dart';

class StatementRelated extends StatelessWidget {
  const StatementRelated({super.key, required this.cubit});
  final StatementListCubit cubit;

  @override
  Widget build(BuildContext context) {
    final currency = cubit.currency;
    final docs = cubit.documents?.fold((_) => null, (rows) => rows);
    final advances = cubit.advances?.fold((_) => null, (rows) => rows);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(
          StatementKeys.openDocuments,
          type: AppTextType.titleMedium,
        ),
        const AppText(StatementKeys.openNotice),
        if (docs == null)
          AppText(
            cubit.documents?.fold(
                  (f) => f.messageKey,
                  (_) => StatementKeys.unavailable,
                ) ??
                StatementKeys.unavailable,
          )
        else if (docs.isEmpty)
          const AppText(StatementKeys.noDocuments)
        else
          for (final doc in docs)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(doc.number),
                  AppText(StatementKeys.entryType(doc.kind)),
                  statementField(
                    StatementKeys.remaining,
                    statementAmount(doc.remaining, currency),
                  ),
                  statementField(
                    StatementKeys.due,
                    AppDateText(value: doc.due, dateOnly: true),
                  ),
                  if (doc.overdueDays > 0)
                    statementField(
                      StatementKeys.overdue,
                      AppText.raw(doc.overdueDays.toString()),
                    ),
                ],
              ),
            ),
        const AppText(StatementKeys.advances, type: AppTextType.titleMedium),
        const AppText(StatementKeys.advanceScope),
        if (advances == null)
          AppText(
            cubit.advances?.fold(
                  (f) => f.messageKey,
                  (_) => StatementKeys.unavailable,
                ) ??
                StatementKeys.unavailable,
          )
        else if (advances.isEmpty)
          const AppText(StatementKeys.noAdvances)
        else
          for (final advance in advances)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (advance.number != null) AppText.raw(advance.number!),
                  AppDateText(value: advance.date, dateOnly: true),
                  statementField(
                    StatementKeys.original,
                    statementAmount(advance.original, currency),
                  ),
                  statementField(
                    StatementKeys.applied,
                    statementAmount(advance.applied, currency),
                  ),
                  statementField(
                    StatementKeys.remaining,
                    statementAmount(advance.remaining, currency),
                  ),
                ],
              ),
            ),
        if (docs != null &&
            docs.any((d) => cubit.operableBranches.contains(d.branchId)))
          AppButton(
            StatementKeys.applyAdvance,
            onPressed: () async {
              final changed = await showStatementAdvanceDialog(
                context,
                cubit,
                docs,
              );
              if (changed == true && !cubit.isClosed) await cubit.refresh();
            },
          ),
      ],
    );
  }
}
