import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

class AppTab {
  const AppTab({
    required AppKey this.label,
    required this.child,
    this.count,
    this.dirty = false,
    this.statusLabel,
  }) : labelOnly = false,
       rawLabel = null;

  /// A query selector has no separate tab content to mount.
  const AppTab.selector({required AppKey this.label})
    : rawLabel = null,
      child = const SizedBox.shrink(),
      count = null,
      dirty = false,
      statusLabel = null,
      labelOnly = true;

  /// Data values (e.g. ISO currency codes) are not localization keys.
  const AppTab.rawSelector({required String label})
    : label = null,
      rawLabel = label,
      child = const SizedBox.shrink(),
      count = null,
      dirty = false,
      statusLabel = null,
      labelOnly = true;

  final AppKey? label;
  final String? rawLabel;
  final Widget child;
  final bool labelOnly;
  final int? count;

  /// Shows a small marker (and a screen-reader label) on a tab whose content
  /// has unsaved changes. The state is owned by the screen, not by the tabs.
  final bool dirty;
  final AppKey? statusLabel;
}

/// Scrollable, keyboard-accessible tabs. Children stay mounted when inactive.
///
/// [selectedIndex] lets the owner drive the selected tab (for example from a
/// route query parameter). Changing it moves the tabs without calling
/// [onChanged]; user taps still call [onChanged] so the owner can update its
/// route. Leave it null for the old uncontrolled behavior.
class AppTabs extends StatefulWidget {
  const AppTabs({
    super.key,
    required this.tabs,
    this.initialIndex = 0,
    this.selectedIndex,
    this.onChanged,
    this.header,
    this.sizeToActiveTab = false,
  }) : assert(tabs.length > 0);

  /// Shared content shown once between the tab bar and the active tab.
  final Widget? header;

  /// Takes the height of the active tab instead of the tallest visited one.
  /// Inactive tabs keep their state.
  final bool sizeToActiveTab;

  final List<AppTab> tabs;
  final int initialIndex;
  final int? selectedIndex;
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
    // Preserve the legacy uncontrolled callback; controlled owners already
    // provide the selected value and must not receive an initialization event.
    if (widget.selectedIndex == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onChanged?.call(_controller.index);
      });
    }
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
    final selected = widget.selectedIndex;
    if (selected != null &&
        (selected != oldWidget.selectedIndex ||
            oldWidget.tabs.length != widget.tabs.length)) {
      final target = selected.clamp(0, widget.tabs.length - 1);
      if (target != _controller.index) {
        _controller.removeListener(_handleChanged);
        _controller.index = target;
        _controller.addListener(_handleChanged);
        _index = target;
      }
    }
  }

  void _createController({int? previousIndex}) {
    final initial =
        (widget.selectedIndex ?? previousIndex ?? widget.initialIndex).clamp(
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

  Widget _tabContent(int index) => _KeepAliveTab(
    key: ValueKey(index),
    active: index == _index,
    child: widget.tabs[index].child,
  );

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
                    if (tab.rawLabel case final label?)
                      AppText.raw(label, type: AppTextType.bodyMedium)
                    else
                      AppText(tab.label!, type: AppTextType.bodyMedium),
                    if (tab.dirty) ...[
                      SizedBox(width: context.ui.spacing.xs),
                      const _AppTabDirtyDot(),
                    ],
                    if (tab.statusLabel case final statusLabel?) ...[
                      SizedBox(width: context.ui.spacing.xs),
                      AppText(
                        statusLabel,
                        type: AppTextType.labelSmall,
                        color: context.ui.theme.colors.onSurfaceVariant,
                      ),
                    ],
                    if (tab.count case final count?) ...[
                      SizedBox(width: context.ui.spacing.xs),
                      _AppTabCountBadge(count: count),
                    ],
                  ],
                ),
              ),
          ],
        ),
        // Both slots are always present so the content below keeps its state.
        widget.header ?? const SizedBox.shrink(),
        if (widget.tabs.every((tab) => tab.labelOnly))
          const SizedBox.shrink()
        else if (widget.sizeToActiveTab)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < widget.tabs.length; index++)
                Visibility(
                  key: ValueKey(index),
                  visible: index == _index,
                  maintainState: true,
                  child: _tabContent(index),
                ),
            ],
          )
        else
          IndexedStack(
            index: _index,
            alignment: AlignmentDirectional.topStart,
            children: [
              for (var index = 0; index < widget.tabs.length; index++)
                _tabContent(index),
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

class _AppTabDirtyDot extends StatelessWidget {
  const _AppTabDirtyDot();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppTabsKeys.unsavedChanges.tr(context: context),
      child: SizedBox.square(
        dimension: context.ui.spacing.sm,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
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
