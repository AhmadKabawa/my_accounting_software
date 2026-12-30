import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';
import 'package:accounting_software/app/core/access/presentation/access_status_gate.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/shell_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/helper/responsive_helper.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_navigation_bar/app_navigation_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scope_selector/scope_selector.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_shell/app_shell_top_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_sidebar/app_double_sidebar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_sidebar/app_sidebar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/shell/destinations.dart';
import 'package:accounting_software/app/features/pos/presentation/routing/pos_routes.dart';
import 'package:accounting_software/app/features/auth/presentation/cubit/session/session_cubit.dart';
import 'package:accounting_software/app/features/auth/presentation/localization/auth_keys.dart';

const _mobileDestinationOverflowThreshold = 5;
const _mobileVisibleDestinationsWhenOverflow = 4;

Future<bool> runGuardedUserMenuAction({
  required AppMenuEntry entry,
  required Future<bool> Function() confirmAllForms,
  required bool Function() isMounted,
  required void Function() discardAll,
}) async {
  if (entry.requiresUnsavedChangesCheck) {
    if (!await confirmAllForms() || !isMounted()) return false;
  }

  final succeeded = entry.onSelectedGuardedAsync != null
      ? await entry.onSelectedGuardedAsync!()
      : entry.onSelectedAsync != null
      ? await _runAsyncMenuAction(entry)
      : _runSyncMenuAction(entry);

  if (entry.requiresUnsavedChangesCheck && succeeded) discardAll();
  return succeeded;
}

Future<bool> _runAsyncMenuAction(AppMenuEntry entry) async {
  await entry.onSelectedAsync!();
  return true;
}

bool _runSyncMenuAction(AppMenuEntry entry) {
  entry.onSelected();
  return true;
}

class AppShell extends StatelessWidget {
  /// Below this width the docked panel starts folded: the page keeps its
  /// 1200 maximum width only when rail (88) + panel (272) + 1200 fit, and
  /// laptops of 1366 do not.
  static const _compactDesktopWidth = 1440.0;

  final StatefulNavigationShell navigationShell;
  final List<AppDestination>? _destinations;
  List<AppDestination> get destinations => _destinations ?? appDestinations;
  final List<AppMenuEntry> userMenuEntries;
  final List<AppBreadcrumbItem> breadcrumbs;
  final List<AppBreadcrumbItem> Function(GoRouterState state)?
  breadcrumbBuilder;
  final Future<bool> Function(ScopeOption)? beforeBranchChange;
  final AppKey? cashierSessionKey;
  final Widget? displayCurrencyAction;
  final bool supportsCollapsibleSidebar;
  final AppSettingsManager? settingsManager;
  final UnsavedChangesGuard? unsavedChangesGuard;
  final Future<bool> Function(int destinationBranch)? beforeDestinationChange;

  const AppShell({
    super.key,
    required this.navigationShell,
    List<AppDestination>? destinations,
    this.userMenuEntries = const [],
    this.breadcrumbs = const [],
    this.breadcrumbBuilder,
    this.beforeBranchChange,
    this.cashierSessionKey,
    this.displayCurrencyAction,
    this.supportsCollapsibleSidebar = false,
    this.settingsManager,
    this.unsavedChangesGuard,
    this.beforeDestinationChange,
  }) : _destinations = destinations;

  /// The entry that owns the current page: the one listing it, else the one
  /// whose primary (then any) branch is open. -1 when none does.
  static int _ownerOf(List<AppDestination> list, String? path, int branch) {
    var index = list.indexWhere(
      (d) => d.item.children.any((c) => AppSidebar.isChildActive(c, path)),
    );
    if (index < 0) index = list.indexWhere((d) => d.branchIndex == branch);
    if (index < 0) index = list.indexWhere((d) => d.branches.contains(branch));
    return index;
  }

  /// "More" on a phone: the overflow destinations as a main/sub tree (each
  /// destination followed by its children), not a flat list.
  Future<void> _showMore(
    BuildContext context,
    List<AppDestination> overflow,
    AppDestination? active,
  ) async {
    final picked = await showModalBottomSheet<_MoreChoice>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => _MoreTree(
        destinations: overflow,
        activePath: _activePath(context),
        active: active,
      ),
    );
    if (picked == null || !context.mounted) return;
    final path = picked.path;
    if (path == null) {
      await _open(context, picked.destination);
      return;
    }
    final branch = picked.destination.branchIndex;
    if (!await _canNavigateTo(context, branch) || !context.mounted) return;
    context.go(path);
  }

  Future<bool> _canNavigateTo(
    BuildContext context,
    int destinationBranch,
  ) async {
    final beforeChange = beforeDestinationChange;
    if (beforeChange != null) {
      final allowed = await beforeChange(destinationBranch);
      if (!allowed || !context.mounted) return false;
    }
    // Switching to another indexedStack branch preserves the current form.
    // Only reselecting the active destination resets its initial location.
    if (destinationBranch != navigationShell.currentIndex) return true;
    final guard = unsavedChangesGuard;
    if (guard == null) return true;
    final allowed = await guard.confirmBranch(navigationShell.currentIndex);
    return allowed && context.mounted;
  }

  Future<void> _open(BuildContext context, AppDestination destination) async {
    final branch = destination.branchIndex;
    if (!await _canNavigateTo(context, branch) || !context.mounted) return;
    final path = destination.landingPath;
    if (path != null) {
      context.go(path);
      return;
    }
    final isActiveBranch = branch == navigationShell.currentIndex;
    navigationShell.goBranch(branch, initialLocation: isActiveBranch);
    if (isActiveBranch) unsavedChangesGuard?.discardBranch(branch);
  }

  Future<void> _selectOverview(
    BuildContext context,
    AppDestination destination,
  ) async {
    if (!destination.item.showOverview) return _open(context, destination);
    final branch = destination.branchIndex;
    if (!await _canNavigateTo(context, branch) || !context.mounted) return;
    final isActiveBranch = branch == navigationShell.currentIndex;
    navigationShell.goBranch(branch, initialLocation: true);
    if (isActiveBranch) unsavedChangesGuard?.discardBranch(branch);
  }

  Future<bool> _confirmAllForms() async {
    final guard = unsavedChangesGuard;
    if (guard == null) return true;
    return guard.confirmAll();
  }

  /// Current location, to highlight a sidebar child. Null outside a router.
  String? _activePath(BuildContext context) =>
      GoRouter.maybeOf(context)?.routeInformationProvider.value.uri.path;

  @override
  Widget build(BuildContext context) {
    assert(() {
      final owned = {for (final d in destinations) ...d.branches};
      final count = navigationShell.route.branches.length;
      return owned.length == count && owned.every((b) => b >= 0 && b < count);
    }(), 'AppShell: destinations must own every branch of the shell route');

    final access = context.watch<AccessCubit>();
    final allowed = filterDestinations(
      destinations,
      access.can,
      hasBranchRead:
          access.state.isReady &&
          (access.state.snapshot?.viewableBranches.isNotEmpty ?? false),
    );
    final visible = [
      for (final destination in allowed)
        if (destination.showInNavigation) destination,
    ];
    final branch = navigationShell.currentIndex;
    final path = _activePath(context);
    final current = _ownerOf(visible, path, branch);
    final owner = _ownerOf(allowed, path, branch);
    // A page without a menu entry (the profile) highlights nothing.
    final activeIndex = current >= 0 ? current : (owner >= 0 ? -1 : 0);

    if (access.state.isReady && owner == -1 && visible.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        navigationShell.goBranch(visible.first.branchIndex);
      });
    }

    final items = [for (final destination in visible) destination.item];
    Future<void> onSelect(int index) => _open(context, visible[index]);
    Future<bool> confirmBranchChange(ScopeOption option) async {
      final ownerAllows = await beforeBranchChange?.call(option) ?? true;
      if (!ownerAllows || !context.mounted) return false;
      return await _confirmAllForms() && context.mounted;
    }

    Future<void> selectBranch(int branchId) async {
      final previousBranchId = access.state.selectedBranchId;
      await access.selectBranch(branchId);
      if (previousBranchId != branchId &&
          access.state.isReady &&
          access.state.selectedBranchId == branchId) {
        unsavedChangesGuard?.discardAll();
      }
    }

    final guardedUserMenuEntries = [
      for (final entry in userMenuEntries)
        AppMenuEntry(
          label: entry.label,
          icon: entry.icon,
          enabled: entry.enabled,
          requiresUnsavedChangesCheck: entry.requiresUnsavedChangesCheck,
          onSelected: () {},
          onSelectedAsync: entry.onSelectedAsync,
          onSelectedGuardedAsync: () => runGuardedUserMenuAction(
            entry: entry,
            confirmAllForms: _confirmAllForms,
            isMounted: () => context.mounted,
            discardAll: () => unsavedChangesGuard?.discardAll(),
          ),
        ),
    ];
    final shellContent = unsavedChangesGuard == null
        ? navigationShell
        : UnsavedChangesGuardScope(
            guard: unsavedChangesGuard!,
            activeBranchIndex: navigationShell.currentIndex,
            child: navigationShell,
          );
    final snapshot = access.state.snapshot;
    final titleKey = owner >= 0
        ? allowed[owner].item.label
        : visible.isNotEmpty
        ? visible.first.item.label
        : null;

    final routeBreadcrumbs =
        breadcrumbBuilder?.call(GoRouterState.of(context)) ?? breadcrumbs;

    PreferredSizeWidget? buildTopBar({Widget? leading}) =>
        snapshot != null && titleKey != null
        ? AppShellTopBar(
            leading: leading,
            titleKey: titleKey,
            snapshot: snapshot,
            selectedBranchId: access.state.selectedBranchId,
            onBranchChanged: selectBranch,
            beforeBranchChange: unsavedChangesGuard == null
                ? beforeBranchChange
                : confirmBranchChange,
            breadcrumbs: routeBreadcrumbs,
            cashierSessionKey: cashierSessionKey,
            displayCurrencyAction: displayCurrencyAction,
            userMenuEntries: guardedUserMenuEntries,
          )
        : null;
    final topBar = buildTopBar();

    // Tablet and desktop: the module rail plus the page panel. On a tablet the
    // panel floats over the page (`overlay`) and starts folded.
    Widget withDoubleSidebar({bool overlay = false}) => Scaffold(
      appBar: topBar,
      body: _PersistedDoubleSidebar(
        items: items,
        activeIndex: activeIndex,
        onIndexChanged: onSelect,
        body: shellContent,
        settingsManager: settingsManager,
        collapsible: overlay || supportsCollapsibleSidebar,
        overlay: overlay,
        // A narrow desktop starts with the panel folded (until the user
        // chooses); a wider one keeps it open.
        preferFolded: MediaQuery.sizeOf(context).width < _compactDesktopWidth,
        guard: unsavedChangesGuard,
        branches: [for (final destination in visible) destination.branches],
        activePath: _activePath(context),
        onChildSelected: (path) => context.go(path),
        onOverviewSelected: (index) => _selectOverview(context, visible[index]),
      ),
    );

    return AccessStatusGate(
      signOutLabel: AuthKeys.signOut,
      onSignOut: () async {
        if (!await _confirmAllForms() || !context.mounted) return false;
        final succeeded = await context
            .read<SessionCubit>()
            .signOutWithResult();
        if (succeeded) unsavedChangesGuard?.discardAll();
        return succeeded;
      },
      child: FlashMessageListener(
        child: Rh.builder(
          context: context,
          mobile: (_) {
            final hasOverflow =
                visible.length > _mobileDestinationOverflowThreshold;
            final mobileDestinations = hasOverflow
                ? visible.take(_mobileVisibleDestinationsWhenOverflow).toList()
                : visible;
            final overflow = hasOverflow
                ? visible.skip(_mobileVisibleDestinationsWhenOverflow).toList()
                : <AppDestination>[];
            final mobileItems = [
              for (final destination in mobileDestinations) destination.item,
              if (hasOverflow)
                NavBarItem.icons(icon: AppIcons.more, label: ShellKeys.more),
            ];
            final activeMobileIndex =
                hasOverflow && current >= _mobileVisibleDestinationsWhenOverflow
                ? _mobileVisibleDestinationsWhenOverflow
                : activeIndex;

            return Scaffold(
              // The phone keeps its bottom bar; the menu icon opens the full
              // sidebar (all destinations and their sub-items) as a drawer.
              appBar: buildTopBar(
                leading: Builder(
                  builder: (barContext) => AppIconButton(
                    AppIcons.menu,
                    tooltipKey: ShellKeys.openMenu,
                    onPressed: () => Scaffold.of(barContext).openDrawer(),
                  ),
                ),
              ),
              drawer: Builder(
                builder: (drawerContext) => Drawer(
                  child: AppSidebar(
                    items: items,
                    activeIndex: activeIndex,
                    activePath: _activePath(context),
                    onIndexChanged: (index) {
                      Navigator.of(drawerContext).pop();
                      onSelect(index);
                    },
                    onChildSelected: (path) {
                      Navigator.of(drawerContext).pop();
                      context.go(path);
                    },
                  ),
                ),
              ),
              body: shellContent,
              bottomNavigationBar: mobileItems.isEmpty
                  ? null
                  : _ShellMobileNavigation(
                      items: mobileItems,
                      activeIndex: activeMobileIndex,
                      onDestinationSelected: (index) =>
                          _open(context, mobileDestinations[index]),
                      moreIndex: hasOverflow ? mobileDestinations.length : null,
                      onMoreSelected: () => _showMore(
                        context,
                        overflow,
                        current < 0 ? null : visible[current],
                      ),
                    ),
            );
          },
          // A tablet gets the same two steps, with the panel folded until the
          // user opens it (it then floats over the page).
          tablet: (_) => withDoubleSidebar(overlay: true),
          desktop: (_) => withDoubleSidebar(),
        ),
      ),
    );
  }
}

/// The tablet and desktop sidebar with its preferences: the folded headings
/// are always restored and saved; folding the panel is offered only where
/// [collapsible].
///
/// What a tap does (VS Code activity bar as the precedent):
///
/// * a module with sub-pages: a single tap selects/opens its panel without
///   changing the current route; tapping the selected module folds the panel;
/// * a double tap on a module with sub-pages navigates to its Overview;
/// * a module without sub-pages navigates directly;
/// * a child or the Overview row navigates explicitly; on a tablet the
///   floating panel closes after a child choice.
///
/// The desktop choice is saved; on a tablet (`overlay`) the panel always
/// starts folded and its state is not saved, because the saved choice belongs
/// to the docked panel.
class _PersistedDoubleSidebar extends StatefulWidget {
  const _PersistedDoubleSidebar({
    required this.items,
    required this.activeIndex,
    required this.onIndexChanged,
    required this.body,
    required this.collapsible,
    required this.overlay,
    this.preferFolded = false,
    this.guard,
    this.branches = const [],
    this.settingsManager,
    this.activePath,
    this.onChildSelected,
    this.onOverviewSelected,
  });

  final List<NavBarItem> items;
  final int activeIndex;
  final ValueChanged<int> onIndexChanged;
  final Widget body;
  final bool collapsible;
  final bool overlay;

  /// Where nothing is saved yet, the docked panel starts folded.
  final bool preferFolded;

  /// Marks the modules whose branches hold unsaved changes; [branches]
  /// gives the branches of each item.
  final UnsavedChangesGuard? guard;
  final List<Set<int>> branches;
  final AppSettingsManager? settingsManager;
  final String? activePath;

  final ValueChanged<String>? onChildSelected;
  final ValueChanged<int>? onOverviewSelected;

  @override
  State<_PersistedDoubleSidebar> createState() =>
      _PersistedDoubleSidebarState();
}

class _PersistedDoubleSidebarState extends State<_PersistedDoubleSidebar> {
  // Cashier navigation can expand temporarily without changing the saved
  // desktop preference or hiding the module rail.
  bool _saleFolded = true;
  bool get _inSale => widget.activePath == PosRoutes.sale.path;
  bool get _canFold => widget.collapsible || _inSale;
  bool get _collapsed => _inSale ? _saleFolded : _desktopFolded;
  late bool _desktopFolded =
      widget.overlay || (widget.collapsible && widget.preferFolded);
  bool _restored = false;
  bool _sidebarInteracted = false;
  Set<String> _closedGroups = const {};
  late int _panelIndex = widget.activeIndex;
  Set<int> _dirtyBranches = const {};
  bool _guardSyncScheduled = false;
  bool _railLabels = false;

  @override
  void initState() {
    super.initState();
    _dirtyBranches = widget.guard?.dirtyBranches ?? const {};
    widget.guard?.addListener(_onGuardChanged);
    _restore();
  }

  @override
  void didUpdateWidget(_PersistedDoubleSidebar old) {
    super.didUpdateWidget(old);
    if (old.activePath != widget.activePath && _inSale) _saleFolded = true;
    if (old.activeIndex != widget.activeIndex) {
      _panelIndex = widget.activeIndex;
    }
    if (old.guard != widget.guard) {
      old.guard?.removeListener(_onGuardChanged);
      widget.guard?.addListener(_onGuardChanged);
      _dirtyBranches = widget.guard?.dirtyBranches ?? const {};
    }
  }

  @override
  void dispose() {
    widget.guard?.removeListener(_onGuardChanged);
    super.dispose();
  }

  /// The guard may notify in the middle of a build, so the marks refresh after
  /// the frame instead of calling setState from the listener.
  void _onGuardChanged() {
    if (_guardSyncScheduled) return;
    _guardSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _guardSyncScheduled = false;
      final next = widget.guard?.dirtyBranches ?? const <int>{};
      if (!mounted || setEquals(next, _dirtyBranches)) return;
      setState(() => _dirtyBranches = next);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _restore() async {
    final settings = widget.settingsManager;
    var collapsed = widget.overlay;
    if (!widget.overlay && widget.collapsible) {
      collapsed =
          await settings?.getSidebarCollapsedOrNull() ?? widget.preferFolded;
    }
    final savedClosed = await settings?.getSidebarClosedGroupsOrNull();
    final closed = savedClosed ?? _defaultClosedGroups();
    final railLabels = await settings?.getSidebarRailLabels() ?? false;
    if (!mounted) return;
    setState(() {
      if (!_sidebarInteracted) _desktopFolded = collapsed;
      _closedGroups = closed;
      _railLabels = railLabels;
      _restored = true;
    });
  }

  Set<String> _defaultClosedGroups() {
    final closed = <String>{};
    for (final item in widget.items) {
      String? openGroupId;
      for (final group in item.groups) {
        if (group.title == null) continue;
        final id = AppDoubleSidebar.groupId(item, group);
        openGroupId ??= id;
        if (group.children.any(
          (child) => AppSidebar.isChildActive(child, widget.activePath),
        )) {
          openGroupId = id;
          break;
        }
      }
      for (final group in item.groups) {
        if (group.title == null) continue;
        final id = AppDoubleSidebar.groupId(item, group);
        if (id != openGroupId) closed.add(id);
      }
    }
    return closed;
  }

  Future<void> _toggleRailLabels() async {
    final show = !_railLabels;
    setState(() => _railLabels = show);
    await widget.settingsManager?.setSidebarRailLabels(show);
  }

  Future<void> _toggle() async {
    if (_inSale) {
      setState(() => _saleFolded = !_saleFolded);
      return;
    }
    _sidebarInteracted = true;
    final collapsed = !_collapsed;
    setState(() => _desktopFolded = collapsed);
    if (!widget.overlay) {
      await widget.settingsManager?.setSidebarCollapsed(collapsed);
    }
  }

  bool _hasPanel(int index) =>
      index >= 0 &&
      index < widget.items.length &&
      widget.items[index].children.isNotEmpty;

  void _onItem(int index) {
    if (_hasPanel(index)) {
      // Preferences are restored asynchronously. Keep module selection and
      // panel visibility semantics intact even if the user taps immediately.
      if (!_inSale) _sidebarInteracted = true;
      if (index != _panelIndex) {
        setState(() => _panelIndex = index);
        if (_collapsed && _canFold) _toggle();
        return;
      }
      // A single tap on the currently selected module controls only the
      // second panel. It never navigates away from the current page.
      if (_canFold) _toggle();
      return;
    }

    setState(() => _panelIndex = index);
    widget.onIndexChanged(index);
  }

  void _onOverview(int index) {
    final selectOverview = widget.onOverviewSelected;
    if (selectOverview != null) {
      selectOverview(index);
    } else {
      widget.onIndexChanged(index);
    }
  }

  void _onDoubleTap(int index) {
    if (!_hasPanel(index)) return;
    if (!_inSale) _sidebarInteracted = true;
    if (_panelIndex != index) setState(() => _panelIndex = index);
    if (_collapsed && _canFold) _toggle();
    // The explicit double-tap gesture is the shortcut to the module overview.
    _onOverview(index);
  }

  bool _isActivePath(String path) {
    String trim(String v) =>
        v.length > 1 && v.endsWith('/') ? v.substring(0, v.length - 1) : v;
    final active = widget.activePath;
    return active != null && trim(active) == trim(path);
  }

  void _onChild(String path) {
    if (!_restored || !_canFold) {
      widget.onChildSelected?.call(path);
      return;
    }
    if (_isActivePath(path)) {
      _toggle(); // the page you are on: fold the panel
      return;
    }
    widget.onChildSelected?.call(path);
    if (widget.overlay && !_collapsed) _toggle(); // a floating panel closes
  }

  @override
  Widget build(BuildContext context) => AppDoubleSidebar(
    items: widget.items,
    activeIndex: _panelIndex,
    onIndexChanged: _onItem,
    onDoubleTap: _onDoubleTap,
    onOverviewSelected: () => _onOverview(_panelIndex),
    body: widget.body,
    collapsed: _collapsed,
    overlay: widget.overlay,
    onToggle: _restored && _canFold ? _toggle : null,
    activePath: widget.activePath,
    onChildSelected: _onChild,
    initialClosedGroups: _closedGroups,
    onClosedGroupsChanged: (closed) {
      _closedGroups = closed;
      widget.settingsManager?.setSidebarClosedGroups(closed);
    },
    markedIndexes: {
      for (var i = 0; i < widget.branches.length; i++)
        if (widget.branches[i].any(_dirtyBranches.contains)) i,
    },
    showRailLabels: _railLabels,
    onToggleRailLabels: widget.settingsManager == null
        ? null
        : _toggleRailLabels,
  );
}

/// What the phone "More" sheet returns: a branch, and the child path when a
/// child of it was chosen.
class _MoreChoice {
  const _MoreChoice(this.destination, [this.path]);
  final AppDestination destination;
  final String? path;
}

/// The overflow destinations as a main/sub tree (children indented under
/// their parent with a connecting line).
class _MoreTree extends StatelessWidget {
  const _MoreTree({
    required this.destinations,
    required this.activePath,
    required this.active,
  });

  final List<AppDestination> destinations;
  final String? activePath;
  final AppDestination? active;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: EdgeInsets.all(AppSpacing.md.of(context)),
      shrinkWrap: true,
      children: [
        for (final destination in destinations) ...[
          ListTile(
            selected:
                identical(destination, active) &&
                !destination.item.children.any(
                  (c) => AppSidebar.isChildActive(c, activePath),
                ),
            leading: AppIcon(destination.item.icon),
            title: AppText(destination.item.label),
            onTap: () => Navigator.of(context).pop(_MoreChoice(destination)),
          ),
          if (destination.item.children.isNotEmpty)
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: AppSpacing.xl.of(context),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(
                      color: colors.outlineVariant,
                      width: AppBorderWidth.thin.of(context),
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    for (final child in destination.item.children)
                      ListTile(
                        selected: AppSidebar.isChildActive(child, activePath),
                        leading: AppIcon(child.icon),
                        title: AppText(child.label),
                        onTap: () => Navigator.of(
                          context,
                        ).pop(_MoreChoice(destination, child.path)),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _ShellMobileNavigation extends StatefulWidget {
  const _ShellMobileNavigation({
    required this.items,
    required this.activeIndex,
    required this.onDestinationSelected,
    required this.moreIndex,
    required this.onMoreSelected,
  });

  final List<NavBarItem> items;
  final int activeIndex;
  final ValueChanged<int> onDestinationSelected;
  final int? moreIndex;
  final Future<void> Function() onMoreSelected;

  @override
  State<_ShellMobileNavigation> createState() => _ShellMobileNavigationState();
}

class _ShellMobileNavigationState extends State<_ShellMobileNavigation> {
  bool _moreSheetOpen = false;

  Future<void> _select(int index) async {
    if (widget.moreIndex == null || index != widget.moreIndex) {
      widget.onDestinationSelected(index);
      return;
    }
    if (_moreSheetOpen) return;
    setState(() => _moreSheetOpen = true);
    try {
      await widget.onMoreSelected();
    } finally {
      if (mounted) setState(() => _moreSheetOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppNavigationBar(
    items: widget.items,
    activeIndex: widget.activeIndex,
    onIndexChanged: _select,
    showLabelsAlways: false,
  );
}
