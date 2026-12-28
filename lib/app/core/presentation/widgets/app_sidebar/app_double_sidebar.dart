import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/keys/shell_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/tokens/app_motion.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_navigation_bar/app_navigation_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_sidebar/app_sidebar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_sidebar/app_sidebar_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Desktop and tablet navigation in two steps, laid out around the page
/// ([body]):
///
/// * the **rail** (always there): one icon per module (a [NavBarItem]);
/// * the **panel** (beside the rail): the pages of the selected module, under
///   their headings ([NavBarItem.groups]). Each heading folds on its own; the
///   open/folded headings are reported through [onClosedGroupsChanged] and
///   restored from [initialClosedGroups]. The first row of the panel,
///   "Overview", opens the module's own page, so no hidden gesture is needed.
///
/// A module without sub-pages has no panel: the rail is all there is.
///
/// [collapsed] hides the panel (rail only). When [onToggle] is not null the
/// rail shows the button that folds and unfolds it. The owner decides what a
/// tap on the page already shown does (see `_PersistedDoubleSidebar` in
/// `AppShell`); this widget only reports the taps.
///
/// [overlay] (tablet): the panel floats over the page instead of pushing it,
/// with a scrim behind it; tapping the scrim or pressing Esc calls
/// [onToggle].
///
/// [markedIndexes] puts a dot on those module icons (a branch with unsaved
/// changes). [showRailLabels] shows a short name under each icon; when
/// [onToggleRailLabels] is not null the rail offers the button that switches
/// it. The panel scrolls to the active row when the page changes.
///
/// The owner filters items by permission before passing them.
class AppDoubleSidebar extends StatefulWidget {
  final List<NavBarItem> items;
  final int activeIndex;

  /// A tap on a module icon or on the "Overview" row (the active module's own
  /// page).
  final ValueChanged<int> onIndexChanged;

  /// A rapid second tap on a module icon opens that module's Overview page.
  final ValueChanged<int>? onDoubleTap;

  /// Navigates to the active module's root when its Overview row is selected.
  final VoidCallback? onOverviewSelected;
  final Widget body;
  final bool collapsed;
  final VoidCallback? onToggle;
  final bool overlay;

  /// Current route path; highlights the matching [NavBarChild].
  final String? activePath;

  /// Called with a child's path; the owner navigates.
  final ValueChanged<String>? onChildSelected;

  /// Group ids (see [groupId]) folded at first, e.g. restored from storage.
  final Set<String> initialClosedGroups;

  /// Called with the full set of folded groups whenever it changes.
  final ValueChanged<Set<String>>? onClosedGroupsChanged;

  /// Indexes (into [items]) of modules to mark with a dot.
  final Set<int> markedIndexes;
  final bool showRailLabels;
  final VoidCallback? onToggleRailLabels;

  const AppDoubleSidebar({
    super.key,
    required this.items,
    required this.activeIndex,
    required this.onIndexChanged,
    this.onDoubleTap,
    this.onOverviewSelected,
    required this.body,
    this.collapsed = false,
    this.onToggle,
    this.overlay = false,
    this.activePath,
    this.onChildSelected,
    this.initialClosedGroups = const {},
    this.onClosedGroupsChanged,
    this.markedIndexes = const {},
    this.showRailLabels = false,
    this.onToggleRailLabels,
  });

  /// The stable id of a heading: its module and its title key.
  static String groupId(NavBarItem item, NavBarGroup group) =>
      '${item.label.key}/${group.title?.key ?? ''}';

  @override
  State<AppDoubleSidebar> createState() => _AppDoubleSidebarState();
}

class _AppDoubleSidebarState extends State<AppDoubleSidebar> {
  final Set<String> _closed = {};
  bool _interacted = false;

  /// Put on the row of the page shown, to scroll to it.
  final GlobalKey _activeRowKey = GlobalKey(debugLabel: 'activeSidebarRow');

  NavBarItem? get _active =>
      widget.activeIndex >= 0 && widget.activeIndex < widget.items.length
      ? widget.items[widget.activeIndex]
      : null;

  bool get _hasPanel => _active?.children.isNotEmpty ?? false;
  bool get _panelVisible => _hasPanel && !widget.collapsed;

  @override
  void initState() {
    super.initState();
    _closed.addAll(widget.initialClosedGroups);
    _revealActiveGroup(notify: false);
    _scrollToActive();
  }

  @override
  void didUpdateWidget(AppDoubleSidebar old) {
    super.didUpdateWidget(old);
    if (old.initialClosedGroups != widget.initialClosedGroups && !_interacted) {
      // Storage answered late: restore once, never over the user's choice.
      _closed
        ..clear()
        ..addAll(widget.initialClosedGroups);
      _revealActiveGroup(notify: false);
    }
    if (old.activeIndex != widget.activeIndex ||
        old.activePath != widget.activePath) {
      _revealActiveGroup();
      _scrollToActive();
    } else if (old.collapsed && !widget.collapsed) {
      _scrollToActive(); // the panel just opened
    }
  }

  /// A long list: after the frame, bring the row of the shown page into view.
  void _scrollToActive() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final rowContext = _activeRowKey.currentContext;
      if (!mounted || rowContext == null) return;
      Scrollable.ensureVisible(
        rowContext,
        alignment: 0.5,
        duration: AppMotion.duration(context, AppMotionDuration.base),
        curve: AppMotion.standard,
      );
    });
  }

  /// Going to a page unfolds the heading that holds it, so the page is never
  /// hidden behind a folded heading.
  void _revealActiveGroup({bool notify = true}) {
    final item = _active;
    if (item == null) return;
    var changed = false;
    for (final group in item.groups) {
      if (group.title == null) continue;
      final holdsActive = group.children.any(
        (child) => AppSidebar.isChildActive(child, widget.activePath),
      );
      if (holdsActive &&
          _closed.remove(AppDoubleSidebar.groupId(item, group))) {
        changed = true;
      }
    }
    if (changed && notify) widget.onClosedGroupsChanged?.call({..._closed});
  }

  void _toggleGroup(String id) {
    _interacted = true;
    setState(() {
      if (!_closed.remove(id)) _closed.add(id);
    });
    widget.onClosedGroupsChanged?.call({..._closed});
  }

  @override
  Widget build(BuildContext context) {
    final item = _active;
    final panelStyle = AppSidebarStyle(context);
    final activeChild = item?.children
        .where((child) => AppSidebar.isChildActive(child, widget.activePath))
        .firstOrNull;

    final rail = _Rail(
      items: widget.items,
      activeIndex: widget.activeIndex,
      style: AppSidebarStyle(context, collapsed: true),
      onIndexChanged: widget.onIndexChanged,
      onDoubleTap: widget.onDoubleTap,
      // Nothing to fold when the module has no panel.
      onToggle: _hasPanel ? widget.onToggle : null,
      panelVisible: _panelVisible,
      marked: widget.markedIndexes,
      showLabels: widget.showRailLabels,
      onToggleLabels: widget.onToggleRailLabels,
    );

    Widget? panel;
    if (item != null && _hasPanel) {
      panel = _Panel(
        item: item,
        activeChild: activeChild,
        activeRowKey: _activeRowKey,
        activePath: widget.activePath,
        closedGroups: _closed,
        style: panelStyle,
        onOverview:
            widget.onOverviewSelected ??
            () => widget.onIndexChanged(widget.activeIndex),
        onChild: (path) => widget.onChildSelected?.call(path),
        onToggleGroup: _toggleGroup,
      );
    }

    if (widget.overlay) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          rail,
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: widget.body),
                if (_panelVisible && panel != null) ...[
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onToggle,
                      child: ColoredBox(color: panelStyle.scrim),
                    ),
                  ),
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    child: CallbackShortcuts(
                      bindings: {
                        const SingleActivator(LogicalKeyboardKey.escape): () =>
                            widget.onToggle?.call(),
                      },
                      child: Focus(
                        autofocus: true,
                        child: Material(
                          color: panelStyle.background,
                          elevation: panelStyle.floatingElevation,
                          child: SizedBox(
                            width: panelStyle.width,
                            child: panel,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        rail,
        AnimatedSize(
          duration: AppMotion.duration(context, AppMotionDuration.fast),
          alignment: AlignmentDirectional.centerStart,
          child: _panelVisible && panel != null
              ? SizedBox(width: panelStyle.width, child: panel)
              : const SizedBox.shrink(),
        ),
        Expanded(child: widget.body),
      ],
    );
  }
}

/// The module icons, with the fold button above them.
class _Rail extends StatelessWidget {
  const _Rail({
    required this.items,
    required this.activeIndex,
    required this.style,
    required this.onIndexChanged,
    required this.onDoubleTap,
    required this.onToggle,
    required this.panelVisible,
    required this.marked,
    required this.showLabels,
    required this.onToggleLabels,
  });

  final List<NavBarItem> items;
  final int activeIndex;
  final AppSidebarStyle style;
  final ValueChanged<int> onIndexChanged;
  final ValueChanged<int>? onDoubleTap;
  final VoidCallback? onToggle;
  final bool panelVisible;
  final Set<int> marked;
  final bool showLabels;
  final VoidCallback? onToggleLabels;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.railBackground,
        border: style.border,
      ),
      child: SafeArea(
        child: SizedBox(
          width: style.width,
          child: Column(
            children: [
              // Keep the rail header slot even when the active module has
              // no child panel. Hiding the button must never shift the icons.
              SizedBox(
                height: style.itemMinHeight + style.togglePadding.vertical,
                child: onToggle == null
                    ? null
                    : Padding(
                        padding: style.togglePadding,
                        child: AppIconButton(
                          panelVisible
                              ? AppIcons.sidebarCollapse
                              : AppIcons.sidebarExpand,
                          tooltipKey: panelVisible
                              ? ShellKeys.collapseSidebar
                              : ShellKeys.expandSidebar,
                          onPressed: onToggle,
                        ),
                      ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: style.padding,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => SizedBox(height: style.itemGap),
                  itemBuilder: (context, index) {
                    final selected = index == activeIndex;
                    final hasPanel = items[index].children.isNotEmpty;
                    return _RailItem(
                      item: items[index],
                      selected: selected,
                      // The selected module with a panel exposes the fold hint.
                      hint: selected && hasPanel
                          ? (panelVisible
                                ? ShellKeys.foldMenuHint
                                : ShellKeys.unfoldMenuHint)
                          : null,
                      marked: marked.contains(index),
                      showLabel: showLabels,
                      style: style,
                      onTap: () => onIndexChanged(index),
                      onDoubleTap: hasPanel && onDoubleTap != null
                          ? () => onDoubleTap!(index)
                          : null,
                    );
                  },
                ),
              ),
              if (onToggleLabels != null)
                Padding(
                  padding: style.togglePadding,
                  child: AppIconButton(
                    AppIcons.railLabels,
                    tooltipKey: showLabels
                        ? ShellKeys.hideRailLabels
                        : ShellKeys.showRailLabels,
                    onPressed: onToggleLabels,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.item,
    required this.selected,
    required this.hint,
    required this.marked,
    required this.showLabel,
    required this.style,
    required this.onTap,
    required this.onDoubleTap,
  });

  final NavBarItem item;
  final bool selected;
  final AppKey? hint;
  final bool marked;
  final bool showLabel;
  final AppSidebarStyle style;
  final VoidCallback onTap;
  final VoidCallback? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final label = item.label.tr(context: context);
    final side = style.itemMinHeight;
    final color = style.itemForeground(selected: selected);
    final circle = SizedBox(
      width: side,
      height: side,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Material(
            color: style.itemBackground(selected: selected),
            shape: const CircleBorder(),
            child: Center(
              child: AppIcon.fixed(
                selected ? (item.activeIcon ?? item.icon) : item.icon,
                pixelSize: style.iconSize,
                color: color,
              ),
            ),
          ),
          // Unsaved changes in this module's branch.
          if (marked)
            PositionedDirectional(
              top: 0,
              end: 0,
              child: IgnorePointer(
                child: SizedBox(
                  key: ValueKey('appDoubleSidebar.mark.${item.label.key}'),
                  width: style.markSize,
                  height: style.markSize,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: style.markColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return Semantics(
      label: label,
      hint: hint?.tr(context: context),
      value: marked ? ShellKeys.unsavedChanges.tr(context: context) : null,
      button: true,
      selected: selected,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Center(
          child: Tooltip(
            message: label,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                // Keep single- and double-tap recognition in the same
                // gesture detector. A parent GestureDetector with only
                // onDoubleTap can win the arena against this InkWell and
                // suppress the single-tap callback.
                onTap: onTap,
                onDoubleTap: onDoubleTap,
                borderRadius: BorderRadius.circular(style.itemMinHeight),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    circle,
                    if (showLabel)
                      Padding(
                        padding: EdgeInsets.only(top: style.itemGap),
                        child: AppText(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          type: AppTextType.labelSmall,
                          color: style.railLabelForeground(selected: selected),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The pages of one module: its title, the "Overview" row, then the headings.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.item,
    required this.activeChild,
    required this.activeRowKey,
    required this.activePath,
    required this.closedGroups,
    required this.style,
    required this.onOverview,
    required this.onChild,
    required this.onToggleGroup,
  });

  final NavBarItem item;

  /// The first child matching the current page; null = the module page itself.
  final NavBarChild? activeChild;
  final GlobalKey activeRowKey;
  final String? activePath;
  final Set<String> closedGroups;
  final AppSidebarStyle style;
  final VoidCallback onOverview;
  final ValueChanged<String> onChild;
  final ValueChanged<String> onToggleGroup;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: style.background, border: style.border),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: style.padding,
              child: AppText(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                type: AppTextType.titleSmall,
              ),
            ),
            Expanded(
              // The lists are short: build every row, so the active one always
              // exists to be scrolled to.
              child: SingleChildScrollView(
                padding: style.padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (item.showOverview)
                      _PanelRow(
                        key: activeChild == null ? activeRowKey : null,
                        icon: item.icon,
                        label: ShellKeys.overview,
                        selected: activeChild == null,
                        style: style,
                        onTap: onOverview,
                      ),
                    for (
                      var groupIndex = 0;
                      groupIndex < item.groups.length;
                      groupIndex++
                    )
                      _Group(
                        group: item.groups[groupIndex],
                        topGap: groupIndex == 0 ? 0 : style.groupGap,
                        activeChild: activeChild,
                        activeRowKey: activeRowKey,
                        open: !closedGroups.contains(
                          AppDoubleSidebar.groupId(
                            item,
                            item.groups[groupIndex],
                          ),
                        ),
                        activePath: activePath,
                        style: style,
                        onToggle: () => onToggleGroup(
                          AppDoubleSidebar.groupId(
                            item,
                            item.groups[groupIndex],
                          ),
                        ),
                        onChild: onChild,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One heading and its pages. A group without a title has no heading and
/// cannot be folded.
class _Group extends StatelessWidget {
  const _Group({
    required this.group,
    required this.topGap,
    required this.activeChild,
    required this.activeRowKey,
    required this.open,
    required this.activePath,
    required this.style,
    required this.onToggle,
    required this.onChild,
  });

  final NavBarGroup group;
  final double topGap;
  final NavBarChild? activeChild;
  final GlobalKey activeRowKey;
  final bool open;
  final String? activePath;
  final AppSidebarStyle style;
  final VoidCallback onToggle;
  final ValueChanged<String> onChild;

  @override
  Widget build(BuildContext context) {
    final title = group.title;
    final showChildren = title == null || open;
    return Padding(
      padding: EdgeInsets.only(top: topGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            _GroupHeading(
              title: title,
              open: open,
              active: group.children.any(
                (child) => AppSidebar.isChildActive(child, activePath),
              ),
              style: style,
              onTap: onToggle,
            ),
          AnimatedSize(
            duration: AppMotion.duration(context, AppMotionDuration.fast),
            alignment: AlignmentDirectional.topStart,
            child: showChildren
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final child in group.children)
                        Padding(
                          padding: EdgeInsets.only(top: style.itemGap),
                          child: _PanelRow(
                            key: identical(child, activeChild)
                                ? activeRowKey
                                : null,
                            icon: child.icon,
                            label: child.label,
                            selected: AppSidebar.isChildActive(
                              child,
                              activePath,
                            ),
                            style: style,
                            onTap: () => onChild(child.path),
                          ),
                        ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading({
    required this.title,
    required this.open,
    required this.active,
    required this.style,
    required this.onTap,
  });

  final AppKey title;
  final bool open;
  final bool active;
  final AppSidebarStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = style.groupHeadingForeground;
    final label = title.tr(context: context);
    return Tooltip(
      message: (open ? ShellKeys.collapseSection : ShellKeys.expandSection).tr(
        context: context,
      ),
      child: Semantics(
        label: label,
        button: true,
        expanded: open,
        onTap: onTap,
        child: ExcludeSemantics(
          child: InkWell(
            borderRadius: style.itemRadius,
            onTap: onTap,
            child: Padding(
              padding: style.groupHeadingPadding,
              child: Row(
                children: [
                  Expanded(
                    child: AppText(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      type: AppTextType.labelSmall,
                      color: color,
                    ),
                  ),
                  if (active && !open) ...[
                    SizedBox(
                      width: style.markSize,
                      height: style.markSize,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: style.groupActiveDot,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    SizedBox(width: style.itemGap),
                  ],
                  AppIcon.fixed(
                    open ? AppIcons.collapse : AppIcons.expand,
                    pixelSize: style.chevronSize,
                    color: color,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One page link: the "Overview" row or a child.
class _PanelRow extends StatelessWidget {
  const _PanelRow({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.style,
    required this.onTap,
  });

  final AppIconData icon;
  final AppKey label;
  final bool selected;
  final AppSidebarStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = style.itemForeground(selected: selected);
    return Semantics(
      label: label.tr(context: context),
      button: true,
      selected: selected,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: style.itemBackground(selected: selected),
          borderRadius: style.itemRadius,
          child: InkWell(
            borderRadius: style.itemRadius,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: style.itemMinHeight),
              child: Padding(
                padding: style.itemPadding,
                child: Row(
                  children: [
                    AppIcon.fixed(
                      icon,
                      pixelSize: style.childIconSize,
                      color: color,
                    ),
                    SizedBox(width: style.iconLabelGap),
                    Expanded(
                      child: AppText(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        type: AppTextType.labelMedium,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
