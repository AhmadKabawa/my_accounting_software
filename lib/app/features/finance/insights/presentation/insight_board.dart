import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insights_cubit.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/localization/insight_keys.dart';

import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insight_detail.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insight_values.dart';

class InsightBoard extends StatefulWidget {
  const InsightBoard({super.key, required this.branch, this.compact = false, this.comparing = false});
  final int branch;
  final bool compact, comparing;

  @override
  State<InsightBoard> createState() => _InsightBoardState();
}

class _InsightBoardState extends State<InsightBoard> {
  Topic? selected;
  bool interacted = false;
  @override
  void didUpdateWidget(InsightBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.comparing && widget.comparing && (selected?.current ?? true)) {
      selected = context.read<InsightsCubit>().topics.firstWhere((t) => !t.current);
      interacted = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<InsightsCubit>();
    final ui = context.ui;
    final topics = cubit.topics;
    final time = TimeOfDay.fromDateTime(cubit.requestedAt).format(context);
    return Column(
      spacing: ui.spacing.md,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: ui.spacing.sm,
          runSpacing: ui.spacing.sm,
          children: [
            if (widget.compact)
              const AppText(InsightKeys.title, type: AppTextType.titleLarge),
            if (topics.any((t) => !t.current)) ...[
              AppText.raw(periodText(context, cubit.period), type: AppTextType.titleMedium),
              if (cubit.comparison case final comparison?)
                Wrap(
                  spacing: ui.spacing.sm,
                  children: [
                    const AppText(InsightKeys.previous, type: AppTextType.bodySmall),
                    AppText.raw(periodText(context, comparison), type: AppTextType.titleSmall),
                  ],
                ),
            ],
            AppText.raw(
              InsightKeys.readAt.tr(context: context, namedArgs: {'time': time}),
              type: AppTextType.bodySmall,
              color: ui.theme.colors.onSurfaceVariant,
            ),
            if (widget.compact)
              AppButton(
                InsightKeys.full,
                icon: AppIcons.reports,
                variant: AppButtonVariant.outlined,
                onPressed: () async {
                  await context.push<Object?>(FinanceRoutes.overview.path);
                  if (context.mounted && !cubit.isClosed) await cubit.refresh();
                },
              ),
          ],
        ),
        LayoutBuilder(builder: (context, box) {
          final scaler = MediaQuery.textScalerOf(context);
          final wide = box.maxWidth >= scaler.scale(ScreenEngine.documentSplitBreakpoint);
          final active = !interacted && wide && !widget.compact ? topics.first : selected;
          Widget card(Topic topic) {
            final chosen = active == topic;
            final icon = switch (topic) {
              Topic.balances => AppIcons.cash,
              Topic.income => AppIcons.journal,
              Topic.sales => AppIcons.sale,
              Topic.vouchers => AppIcons.payment,
              Topic.movement => AppIcons.stockTransfers,
              Topic.stock => AppIcons.warehouses,
              Topic.valuation => AppIcons.stockBalances,
            };
            return AppCard(
              padding: wide ? AppSpacing.sm : AppSpacing.md,
              selected: chosen,
              onTap: () => setState(() {
                interacted = true;
                selected = chosen ? null : topic;
              }),
              child: Column(
                spacing: wide ? ui.spacing.xs : ui.spacing.sm,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    spacing: ui.spacing.sm,
                    children: [
                      AppIcon(icon, tone: AppIconTone.primary),
                      Expanded(
                        child: AppText(
                          InsightKeys.values.byName(topic.name),
                          type: AppTextType.titleMedium,
                        ),
                      ),
                      AppIcon(chosen ? AppIcons.collapse : AppIcons.expand,
                          semanticsLabel: InsightKeys.details.tr(context: context)),
                    ],
                  ),
                  InsightValues(topic),
                ],
              ),
            );
          }

          Widget detail(Topic topic) => InsightDetail(
            key: ValueKey(topic), topic: topic, branch: widget.branch,
          );
          if (wide && !widget.compact && active != null) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ui.spacing.md,
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    spacing: ui.spacing.sm,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (final topic in topics) card(topic)],
                  ),
                ),
                Expanded(flex: 3, child: detail(active)),
              ],
            );
          }
          final gap = ui.spacing.sm;
          final width = scaler.scale(AppComponentSize.cardWidth.of(context));
          final columns = ((box.maxWidth + gap) / (width + gap)).floor()
              .clamp(1, topics.length < 3 ? topics.length : 3);
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (var start = 0; start < topics.length; start += columns) ...[
                for (final topic in topics.skip(start).take(columns))
                  SizedBox(
                    width: (box.maxWidth - gap * (columns - 1)) / columns,
                    child: card(topic),
                  ),
                if (active != null && topics.skip(start).take(columns).contains(active))
                  SizedBox(width: box.maxWidth, child: detail(active)),
              ],
            ],
          );
        }),
      ],
    );
  }
}
