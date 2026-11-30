import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge_style.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

class AppTab {
  const AppTab({required this.label, required this.child, this.count});

  final AppKey label;
  final Widget child;
  final int? count;
}

/// Scrollable, keyboard-accessible tabs. Children stay mounted when inactive.
class AppTabs extends StatefulWidget {
  const AppTabs({
    super.key,
    required this.tabs,
    this.initialIndex = 0,
    this.onChanged,
  }) : assert(tabs.length > 0);

  final List<AppTab> tabs;
  final int initialIndex;
  final ValueChanged<int>? onChanged;

  @override
  State<AppTabs> createState() => _AppTabsState();
}

class _AppTabsState extends State<AppTabs> with TickerProviderStateMixin {
  late TabController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _createController();
    _index = _controller.index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onChanged?.call(_controller.index);
    });
  }

  @override
  void didUpdateWidget(covariant AppTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabs.length != widget.tabs.length) {
      final previousIndex = _controller.index;
      _controller.removeListener(_handleChanged);
      _controller.dispose();
      _createController(previousIndex: previousIndex);
      _index = _controller.index;
    }
  }

  void _createController({int? previousIndex}) {
    final initial = (previousIndex ?? widget.initialIndex).clamp(
      0,
      widget.tabs.length - 1,
    );
    _controller = TabController(
      length: widget.tabs.length,
      vsync: this,
      initialIndex: initial,
    )..addListener(_handleChanged);
  }

  void _handleChanged() {
    if (_controller.indexIsChanging || _index == _controller.index) return;
    setState(() => _index = _controller.index);
    widget.onChanged?.call(_index);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.ui.density.isCompact();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabBar(
          controller: _controller,
          isScrollable: true,
          labelPadding: context.ui.padding.symmetric(
            horizontal: compact ? AppSpacing.sm : AppSpacing.md,
          ),
          tabs: [
            for (final tab in widget.tabs)
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppText(tab.label, type: AppTextType.bodyMedium),
                    if (tab.count case final count?) ...[
                      SizedBox(width: context.ui.spacing.xs),
                      _AppTabCountBadge(count: count),
                    ],
                  ],
                ),
              ),
          ],
        ),
        IndexedStack(
          index: _index,
          alignment: AlignmentDirectional.topStart,
          children: [
            for (var index = 0; index < widget.tabs.length; index++)
              _KeepAliveTab(
                key: ValueKey(index),
                active: index == _index,
                child: widget.tabs[index].child,
              ),
          ],
        ),
      ],
    );
  }
}

class _KeepAliveTab extends StatefulWidget {
  const _KeepAliveTab({super.key, required this.child, required this.active});

  final Widget child;
  final bool active;

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  bool _initialized = false;

  @override
  void didUpdateWidget(covariant _KeepAliveTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active) _initialized = true;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (widget.active) _initialized = true;
    return _initialized ? widget.child : const SizedBox.shrink();
  }
}

class _AppTabCountBadge extends StatelessWidget {
  const _AppTabCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final visual = AppBadgeStyle(
      context,
    ).resolve(AppBadgeTone.neutral, AppBadgeSize.small);
    return Semantics(
      label: count.toString(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: visual.background,
          borderRadius: visual.radius,
          border: visual.borderColor == null
              ? null
              : Border.all(
                  color: visual.borderColor!,
                  width: visual.borderWidth,
                ),
        ),
        child: Padding(
          padding: visual.padding,
          child: ExcludeSemantics(
            child: AppText.raw(
              count.toString(),
              type: visual.textType,
              color: visual.foreground,
            ),
          ),
        ),
      ),
    );
  }
}
