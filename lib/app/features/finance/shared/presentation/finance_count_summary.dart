import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';

/// Count-only fallback while the finance monetary summary RPC is unavailable.
class FinanceCountSummary extends StatefulWidget {
  const FinanceCountSummary({
    super.key,
    required this.requestKey,
    required this.totalLabel,
    required this.draftLabel,
    required this.total,
    required this.loading,
    required this.refreshing,
    required this.draftSelected,
    required this.loadDraftCount,
    required this.toggleDraft,
  });

  final Object requestKey;
  final AppKey totalLabel, draftLabel;
  final int? total;
  final bool loading, refreshing, draftSelected;
  final Future<int?> Function() loadDraftCount;
  final VoidCallback toggleDraft;

  @override
  State<FinanceCountSummary> createState() => _FinanceCountSummaryState();
}

class _FinanceCountSummaryState extends State<FinanceCountSummary> {
  Future<int?>? _count;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant FinanceCountSummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requestKey != oldWidget.requestKey ||
        (oldWidget.refreshing && !widget.refreshing) ||
        (oldWidget.total == null) != (widget.total == null)) {
      _load();
    }
  }

  void _load() =>
      _count = widget.total == null ? null : widget.loadDraftCount();

  @override
  Widget build(BuildContext context) => FutureBuilder<int?>(
    key: ValueKey(_count),
    future: _count,
    builder: (context, snapshot) => ListStatsBar<bool>.standard(
      items: [
        StatItem(
          labelKey: widget.totalLabel,
          value: widget.total?.toString(),
          icon: AppIcons.payment,
          tone: AppBadgeTone.info,
        ),
        StatItem(
          labelKey: widget.draftLabel,
          value: snapshot.data?.toString(),
          icon: AppIcons.edit,
          tone: AppBadgeTone.warning,
          filter: snapshot.hasData || widget.draftSelected ? true : null,
        ),
      ],
      selected: widget.draftSelected ? true : null,
      onSelected: (_) => widget.toggleDraft(),
      loading:
          widget.loading || snapshot.connectionState == ConnectionState.waiting,
    ),
  );
}
