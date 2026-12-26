import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import '../data/adjustment_repository.dart';
import '../data/adjustment_lookups.dart';
import '../domain/adjustment_access.dart';
import '../domain/adjustment_query.dart';
import '../domain/balance_adjustment.dart';
import 'adjustment_keys.dart';
import 'adjustment_options_cubit.dart';
import 'adjustments_cubit.dart';
import 'adjustments_list_config.dart';

class AdjustmentsPage extends StatelessWidget {
  const AdjustmentsPage({
    super.key,
    required this.access,
    required this.repository,
    required this.lookups,
    required this.messages,
  });
  final AccessCubit access;
  final AdjustmentRepository repository;
  final AdjustmentLookups lookups;
  final FlashMessages messages;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (_, state) {
      if (!access.can(AdjustmentAccess.read)) {
        return FinanceAccessPage(
          titleKey: AdjustmentKeys.title,
          access: access,
        );
      }
      return MultiBlocProvider(
        key: ValueKey(state.snapshot),
        providers: [
          BlocProvider.value(value: access),
          BlocProvider(
            create: (_) => AdjustmentOptionsCubit(lookups, access)..load(),
          ),
        ],
        child: BlocBuilder<AdjustmentOptionsCubit, AdjustmentOptionsState>(
          builder: (context, state) => switch (state) {
            AdjustmentOptionsLoading() => const FinanceStatusPage(
              titleKey: AdjustmentKeys.title,
              loading: true,
            ),
            AdjustmentOptionsFailure(:final failure) => FinanceStatusPage(
              titleKey: AdjustmentKeys.title,
              messageKey: failure.messageKey,
              onRetry: context.read<AdjustmentOptionsCubit>().load,
            ),
            AdjustmentOptionsReady() =>
              CrudListScreen<
                BalanceAdjustment,
                AdjustmentQuery,
                AdjustmentsCubit,
                PagedMutationKind
              >(
                config: adjustmentsListConfig(
                  () => AdjustmentsCubit(repository, lookups, access, messages),
                  state,
                ),
              ),
          },
        ),
      );
    },
  );
}
