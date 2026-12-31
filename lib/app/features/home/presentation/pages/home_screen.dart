import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/cubit/dashboard_cubit.dart';
import 'package:accounting_software/app/features/home/presentation/model/dashboard_plan.dart';
import 'package:accounting_software/app/features/home/presentation/widgets/workspace_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/home/presentation/localization/home_keys.dart';
import 'package:accounting_software/app/features/home/presentation/model/dashboard_card_definition.dart';
import 'package:accounting_software/app/features/home/presentation/widgets/dashboard_card.dart';

/// AUTH-04: dashboard reserved for permission-filtered indicators.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.registeredRoutes,
    this.definitions,
    this.planner,
    this.repository,
  }) : assert((planner == null) == (repository == null));

  final DashboardPlanner? planner;
  final DashboardRepository Function()? repository;
  final List<RouteItem> registeredRoutes;
  final List<DashboardCardDefinition>? definitions;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    if (planner != null) {
      final state = access.state;
      if (!state.isReady && state.status != AccessStatus.failure) {
        return const DashboardTemplate(
          titleKey: HomeKeys.dashboardTitle,
          cards: [],
          state: AppPageState.loading,
        );
      }
      final plan = planner!(access, registeredRoutes);
      if (plan != null &&
          (plan.indicators.isNotEmpty || plan.tasks.isNotEmpty || plan.summary != null)) {
        return BlocProvider(
          key: ValueKey((
            state.snapshot,
            state.selectedBranchId,
            registeredRoutes,
          )),
          create: (_) => DashboardCubit(plan, repository!())..refresh(),
          child: const WorkspaceDashboard(),
        );
      }
      if (state.needsBranchSelection || state.status == AccessStatus.failure) {
        final error = state.status == AccessStatus.failure;
        return DashboardTemplate.sections(
          titleKey: HomeKeys.dashboardTitle,
          child: AppEmptyState(
            icon: error ? AppIcons.error : AppIcons.branches,
            titleKey: error ? HomeKeys.accessError : HomeKeys.chooseBranch,
            descriptionKey: error ? HomeKeys.unavailable : HomeKeys.branchHint,
            action: error
                ? AppButton(CommonKeys.retry, onPressed: access.retry)
                : null,
          ),
        );
      }
    }
    final available = availableDashboardCards(
      definitions: definitions ?? dashboardCardDefinitions,
      registeredRoutes: registeredRoutes,
      can: access.can,
      accessReady: access.state.isReady,
      hasBranchRead:
          access.state.isReady &&
          (access.state.snapshot?.viewableBranches.isNotEmpty ?? false),
    );
    final cards = [
      for (final definition in available)
        DashboardCard(
          definition: definition,
          onTap: () => context.go(definition.destination.path),
        ),
    ];

    return DashboardTemplate(
      titleKey: HomeKeys.dashboardTitle,
      state: cards.isEmpty ? AppPageState.empty : AppPageState.content,
      cards: cards,
      emptyState: AppEmptyState(
        icon: AppIcons.home,
        titleKey: HomeKeys.noAvailableCardsTitle,
        descriptionKey: HomeKeys.noAvailableCardsDescription,
      ),
    );
  }
}
