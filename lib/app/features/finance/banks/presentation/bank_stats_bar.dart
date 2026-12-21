import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_stats_cubit.dart';

class BankStatsBar extends StatelessWidget {
  const BankStatsBar({
    super.key,
    required this.query,
    required this.state,
    required this.onSelected,
  });

  final BankQuery query;
  final BankStatsState state;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final selected = query.active == null
        ? 'all'
        : query.active!
        ? 'active'
        : 'inactive';

    return ListStatsBar<String>(
      selected: selected,
      loading: state.loading,
      onSelected: onSelected,
      items: [
        StatItem(
          labelKey: BankKeys.total,
          value: state.counts['all']?.toString(),
          icon: AppIcons.cash,
          tone: AppBadgeTone.info,
          filter: 'all',
        ),
        StatItem(
          labelKey: BankKeys.active,
          value: state.counts['active']?.toString(),
          icon: AppIcons.success,
          tone: AppBadgeTone.success,
          filter: 'active',
        ),
        StatItem(
          labelKey: BankKeys.inactive,
          value: state.counts['inactive']?.toString(),
          icon: AppIcons.block,
          tone: AppBadgeTone.neutral,
          filter: 'inactive',
        ),
      ],
    );
  }
}
