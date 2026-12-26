import 'package:flutter/widgets.dart';

import 'list_stats_bar.dart';
import 'stat_item.dart';

/// Refreshes authoritative list metrics when their query scope changes.
class ListQueryStats<F> extends StatefulWidget {
  const ListQueryStats({
    super.key,
    required this.requestKey,
    required this.items,
    required this.loadCounts,
    this.refreshing = false,
    this.selected,
    this.onSelected,
  });

  final Object requestKey;
  final List<StatItem<F>> items;
  final Future<List<int?>> Function() loadCounts;
  final bool refreshing;
  final F? selected;
  final ValueChanged<F>? onSelected;

  @override
  State<ListQueryStats<F>> createState() => _ListQueryStatsState<F>();
}

class _ListQueryStatsState<F> extends State<ListQueryStats<F>> {
  late Future<List<int?>> _counts = widget.loadCounts();

  @override
  void didUpdateWidget(covariant ListQueryStats<F> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requestKey != oldWidget.requestKey ||
        (oldWidget.refreshing && !widget.refreshing)) {
      _counts = widget.loadCounts();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<int?>>(
    key: ValueKey(_counts),
    future: _counts,
    builder: (context, snapshot) {
      final counts = snapshot.data;
      return ListStatsBar<F>.standard(
        selected: widget.selected,
        onSelected: widget.onSelected,
        loading: snapshot.connectionState == ConnectionState.waiting,
        items: [
          for (final (index, item) in widget.items.indexed)
            StatItem(
              labelKey: item.labelKey,
              value: counts == null ? null : counts[index]?.toString(),
              icon: item.icon,
              tone: item.tone,
              filter: counts == null || counts[index] == null
                  ? null
                  : item.filter,
            ),
        ],
      );
    },
  );
}
