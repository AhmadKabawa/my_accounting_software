import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/party_list_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_stats_cubit.dart';

class PartyStatsBar extends StatelessWidget {
  const PartyStatsBar({super.key, required this.cubit});
  final PartyListCubit cubit;

  @override
  Widget build(BuildContext context) => BlocBuilder<PartyStatsCubit, PartyStatsState>(
    bloc: cubit.stats,
    builder: (context, state) {
      final active = cubit.state.query.active;
      return ListStatsBar<String>(
        selected: active == null ? 'all' : active ? 'active' : 'inactive',
        loading: state.loading,
        onSelected: (key) => cubit.setQuery(cubit.state.query.copyWith(
          page: 1, active: key == 'active', clearActive: key == 'all',
        )),
        items: [
          StatItem(labelKey: PartyKeys.all, value: state.counts['all']?.toString(),
            icon: AppIcons.customers, tone: AppBadgeTone.info, filter: 'all'),
          StatItem(labelKey: PartyKeys.active, value: state.counts['active']?.toString(),
            icon: AppIcons.success, tone: AppBadgeTone.success, filter: 'active'),
          StatItem(labelKey: PartyKeys.inactive, value: state.counts['inactive']?.toString(),
            icon: AppIcons.block, tone: AppBadgeTone.neutral, filter: 'inactive'),
        ],
      );
    },
  );
}
