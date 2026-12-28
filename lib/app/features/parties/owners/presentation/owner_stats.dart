import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_access.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';

class OwnerStats extends StatefulWidget {
  const OwnerStats({super.key, required this.cubit, required this.query,
    required this.refreshing, required this.selected, required this.onSelected});
  final OwnerListCubit cubit;
  final OwnerQuery query;
  final bool refreshing;
  final PartyStatusFilter selected;
  final ValueChanged<PartyStatusFilter> onSelected;

  @override
  State<OwnerStats> createState() => _OwnerStatsState();
}

class _OwnerStatsState extends State<OwnerStats> {
  late Future<(List<int?>, Decimal?)> _future = _load();

  Future<(List<int?>, Decimal?)> _load() async {
    final cubit = widget.cubit;
    final query = widget.query.copyWith(clearActive: true, page: 1);
    final user = cubit.access.state.snapshot?.userId;
    final counts = Future.wait([
      cubit.count(query), cubit.count(query.copyWith(active: true)),
      cubit.count(query.copyWith(active: false)),
    ]);
    final share = await cubit.repository.activeShare();
    final values = await counts;
    if (!OwnerAccess.canRead(cubit.access) || user != cubit.access.state.snapshot?.userId) {
      return (const [null, null, null], null);
    }
    return (values, share.fold((_) => null, (value) => value));
  }

  @override
  void didUpdateWidget(covariant OwnerStats oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cubit != oldWidget.cubit || widget.query.search != oldWidget.query.search ||
        oldWidget.refreshing && !widget.refreshing) _future = _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<(List<int?>, Decimal?)>(
    key: ValueKey(_future), future: _future,
    builder: (_, snapshot) {
      final values = snapshot.data?.$1 ?? const <int?>[null, null, null];
      final total = snapshot.data?.$2;
      final loading = snapshot.connectionState == ConnectionState.waiting;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListStatsBar<PartyStatusFilter>.standard(
          loading: loading, selected: widget.selected, onSelected: widget.onSelected,
          items: [
            StatItem(labelKey: PartyKeys.all, value: values[0]?.toString(), icon: AppIcons.customers,
              tone: AppBadgeTone.neutral, filter: values[0] == null ? null : PartyStatusFilter.all),
            StatItem(labelKey: PartyKeys.active, value: values[1]?.toString(), icon: AppIcons.check,
              tone: AppBadgeTone.success, filter: values[1] == null ? null : PartyStatusFilter.active),
            StatItem(labelKey: PartyKeys.inactive, value: values[2]?.toString(), icon: AppIcons.info,
              tone: AppBadgeTone.neutral, filter: values[2] == null ? null : PartyStatusFilter.inactive),
            StatItem(labelKey: OwnerKeys.totalShare, value: total?.toString(), icon: AppIcons.info,
              tone: AppBadgeTone.neutral),
          ],
        ),
        if (!loading && total == null)
          const InlineBanner(messageKey: OwnerKeys.shareUnavailable, variant: InlineBannerVariant.info),
        if (!loading && total != null && total != Decimal.fromInt(100))
          const InlineBanner(messageKey: OwnerKeys.shareWarning, variant: InlineBannerVariant.warning),
      ]);
    },
  );
}
