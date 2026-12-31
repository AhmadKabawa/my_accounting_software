import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insights_cubit.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/localization/insight_keys.dart';

import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight_scope.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insight_board.dart';
import 'package:accounting_software/app/features/finance/presentation/finance_overview_screen.dart';

class FinanceReport extends StatefulWidget {
  const FinanceReport({super.key, required this.scope, required this.create});
  final InsightScope scope;
  final InsightFactory create;

  @override
  State<FinanceReport> createState() => _FinanceReportState();
}

class _FinanceReportState extends State<FinanceReport> {
  Span span = Span.day;
  DateTime anchor = DateTime.now();
  DateTime? reference;
  bool directory = false;
  late final InsightsCubit cubit;

  @override
  void initState() {
    super.initState();
    cubit = InsightsCubit(
      widget.create(widget.scope), widget.scope.topics, span.at(anchor), null,
    )..refresh();
  }

  @override
  void dispose() {
    cubit.close();
    super.dispose();
  }

  void updatePeriod(VoidCallback update) {
    if (!mounted) return;
    setState(update);
    cubit.changePeriods(
      span.at(anchor), reference == null ? null : span.at(reference!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    final ui = context.ui;
    if (directory) {
      return FinanceOverviewScreen(
        backToReport: () {
          setState(() => directory = false);
          cubit.refresh();
        },
      );
    }
    final hasActivity = scope.topics.any((topic) => !topic.current);
    return DashboardTemplate.sections(
      titleKey: InsightKeys.title,
      subtitle: AppText.raw(scope.branch.name, type: AppTextType.titleMedium),
      action: AppButton(
        InsightKeys.directory,
        icon: AppIcons.checklist,
        onPressed: () => setState(() => directory = true),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ui.spacing.md,
        children: [
          Wrap(
            spacing: ui.spacing.md,
            runSpacing: ui.spacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (hasActivity) ...[
                AppChipSelect<Span>(
                  multiple: false,
                  options: [
                    for (final option in Span.values)
                      AppChipOption(
                        value: option,
                        label: InsightKeys.values.byName(option.name).tr(context: context),
                      ),
                  ],
                  selected: {span},
                  onChanged: (values) {
                    if (values.isEmpty) return;
                    updatePeriod(() {
                      span = values.single;
                      if (reference != null) reference = span.previous(anchor);
                    });
                  },
                ),
                AppDatePickerField(
                  fieldWidth: AppFieldWidth.medium,
                  label: InsightKeys.anchor,
                  value: anchor,
                  onChanged: (day) {
                    if (day != null) updatePeriod(() => anchor = day);
                  },
                ),
                if (reference != null)
                  AppDatePickerField(
                    fieldWidth: AppFieldWidth.medium,
                    label: InsightKeys.reference,
                    value: reference,
                    onChanged: (day) => updatePeriod(() => reference = day),
                  ),
                AppButton(
                  reference == null ? InsightKeys.compare : InsightKeys.stop,
                  variant: AppButtonVariant.outlined,
                  onPressed: () => updatePeriod(() {
                    reference = reference == null ? span.previous(anchor) : null;
                  }),
                ),
              ],
              AppButton(
                InsightKeys.refresh,
                icon: AppIcons.refresh,
                variant: AppButtonVariant.text,
                onPressed: cubit.refresh,
              ),
            ],
          ),
          BlocProvider.value(
            value: cubit,
            child: InsightBoard(
              branch: scope.branch.id, comparing: reference != null,
            ),
          ),
        ],
      ),
    );
  }
}
