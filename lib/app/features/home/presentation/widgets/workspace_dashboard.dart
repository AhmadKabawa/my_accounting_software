import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/cubit/dashboard_cubit.dart';
import 'package:accounting_software/app/features/home/presentation/localization/home_keys.dart';
import 'package:accounting_software/app/features/home/presentation/model/dashboard_plan.dart';
import 'package:accounting_software/app/features/home/presentation/widgets/follow_up.dart';
import 'package:accounting_software/app/features/home/presentation/widgets/indicator_content.dart';
import 'package:accounting_software/app/features/home/presentation/widgets/sales_activity.dart';

class WorkspaceDashboard extends StatelessWidget {
  const WorkspaceDashboard({super.key});

  static const _actions = {
    Task.purchase: (HomeKeys.purchase, AppIcons.purchase),
    Task.receipt: (HomeKeys.receipt, AppIcons.receivable),
    Task.payment: (HomeKeys.payment, AppIcons.payable),
    Task.transfer: (HomeKeys.transfer, AppIcons.stockTransfers),
    Task.shifts: (HomeKeys.shifts, AppIcons.shiftHistory),
    Task.reports: (HomeKeys.reports, AppIcons.reports),
    Task.journal: (HomeKeys.journal, AppIcons.journal),
    Task.settings: (HomeKeys.systemSettingsTitle, AppIcons.systemSettings),
  };
  static const _create = {
    Task.purchase,
    Task.receipt,
    Task.payment,
    Task.transfer,
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<DashboardCubit>();
    final plan = cubit.plan;
    final state = cubit.state;
    final ui = context.ui;
    final colors = ui.theme.colors;
    final scopeDate = DateOnly.format(context, state.asOf);
    final time = TimeOfDay.fromDateTime(state.asOf).format(context);
    final queues = plan.indicators.keys
        .where((id) => id != Indicator.sales && id != Indicator.shift)
        .toList();
    final shift = plan.indicators[Indicator.shift];
    final sales = plan.indicators[Indicator.sales];
    final hasCreation = plan.tasks.keys.any(_create.contains);
    final hasLinks = plan.tasks.keys.any((task) => !_create.contains(task));

    Future<void> open(String path) async {
      await context.push<Object?>(path);
      if (context.mounted && !cubit.isClosed) await cubit.refresh();
    }

    Widget actions(bool create) => LayoutBuilder(
      builder: (context, box) {
        final entries = plan.tasks.entries.where(
          (e) => _create.contains(e.key) == create,
        );
        final gap = ui.spacing.sm;
        final min = MediaQuery.textScalerOf(
          context,
        ).scale(AppComponentSize.fieldSmallWidth.of(context));
        final columns = box.maxWidth >= min * 4 + gap * 3
            ? 4
            : box.maxWidth >= min * 2 + gap
            ? 2
            : 1;
        final width = (box.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final entry in entries)
              SizedBox(
                width: width,
                child: AppButton(
                  _actions[entry.key]!.$1,
                  expand: true,
                  icon: _actions[entry.key]!.$2,
                  variant: create
                      ? AppButtonVariant.outlined
                      : AppButtonVariant.text,
                  onPressed: () => open(entry.value),
                ),
              ),
          ],
        );
      },
    );

    Widget panels() {
      final follow = FollowUp(
        items: queues,
        open: (id) => open(plan.indicators[id]!.path),
      );
      if (sales == null) return follow;
      final activity = SalesActivity(onOpen: () => open(sales.path));
      if (queues.isEmpty) return activity;
      return LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth <
              AppComponentSize.formContentWidth.of(context)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [activity, ui.spacing.gap(AppSpacing.md), follow],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: activity),
              ui.spacing.gap(AppSpacing.md, axis: Axis.horizontal),
              Expanded(flex: 2, child: follow),
            ],
          );
        },
      );
    }

    return DashboardTemplate.sections(
      titleKey: HomeKeys.dashboardTitle,
      subtitle: Wrap(
        spacing: ui.spacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const AppIcon(AppIcons.branches, tone: AppIconTone.primary),
          AppText.raw(plan.branchName, type: AppTextType.titleSmall),
          AppText.raw(
            scopeDate,
            type: AppTextType.bodySmall,
            color: colors.onSurfaceVariant,
          ),
          if (plan.indicators.isNotEmpty) ...[
            AppText.raw(
              HomeKeys.asOf.tr(context: context, namedArgs: {'time': time}),
              type: AppTextType.bodySmall,
              color: colors.onSurfaceVariant,
            ),
            AppIconButton(
              AppIcons.refresh,
              tooltipKey: HomeKeys.refresh,
              onPressed: state.values.length == plan.indicators.length
                  ? cubit.refresh
                  : null,
            ),
          ],
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shift != null) ...[
            AppCard(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: ui.spacing.sm,
                runSpacing: ui.spacing.sm,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppIcon(
                        AppIcons.posRegister,
                        tone: AppIconTone.primary,
                        size: AppIconSize.lg,
                      ),
                      ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppText(
                              HomeKeys.shift,
                              type: AppTextType.titleMedium,
                            ),
                            IndicatorContent(
                              Indicator.shift,
                              builder: (value) => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    value.count > 0
                                        ? HomeKeys.active
                                        : HomeKeys.closed,
                                    type: AppTextType.bodyMedium,
                                    color: colors.onSurfaceVariant,
                                  ),
                                  if (value.shiftInvoices case final invoices?)
                                    AppText.raw(
                                      HomeKeys.shiftSales.tr(
                                        context: context,
                                        namedArgs: {
                                          'count': MaterialLocalizations.of(
                                            context,
                                          ).formatDecimal(invoices),
                                        },
                                      ),
                                      type: AppTextType.titleSmall,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  AppButton(
                    (state.values[Indicator.shift]?.count ?? 0) > 0
                        ? HomeKeys.resume
                        : HomeKeys.openPos,
                    icon: AppIcons.posRegister,
                    onPressed: () => open(shift.path),
                  ),
                ],
              ),
            ),
            ui.spacing.gap(AppSpacing.md),
          ],
          if (hasCreation) ...[actions(true), ui.spacing.gap(AppSpacing.md)],
          if (queues.isNotEmpty || sales != null) panels(),
          if (hasLinks) ...[ui.spacing.gap(AppSpacing.md), actions(false)],
        ],
      ),
    );
  }
}
