import 'package:flutter/widgets.dart';
import 'sales_units_view_controller.dart';
import 'sales_units_query.dart';

/// Shared selection adapter that carries the active scroll offset across tabs.
class SalesUnitsTableController extends ChangeNotifier {
  SalesUnitsTableController({
    required this.viewController,
    ScrollController? scrollController,
  }) : _lastActiveTab = viewController.state.activeTab {
    viewController.addListener(_syncScrollPositionAcrossTabs);
    if (scrollController != null) {
      final tab = viewController.state.activeTab;
      _scrollControllers[tab] = scrollController;
      scrollController.addListener(() => _rememberOffset(tab, scrollController));
    }
  }

  final SalesUnitsViewController viewController;
  final Map<SalesUnitsTab, ScrollController> _scrollControllers = {};
  final Map<SalesUnitsTab, double> _verticalOffsets = {};
  final Map<SalesUnitsTab, Set<String>> _visibleRowKeys = {};
  bool _disposed = false;
  SalesUnitsTab _lastActiveTab;

  Set<String> visibleRowKeysFor(SalesUnitsTab tab) =>
      _visibleRowKeys[tab] ?? const <String>{};

  void setVisibleRowKeys(SalesUnitsTab tab, Set<String> keys) {
    if (_disposed) return;
    final current = _visibleRowKeys[tab] ?? const <String>{};
    if (current.length == keys.length && current.containsAll(keys)) return;
    _visibleRowKeys[tab] = Set<String>.unmodifiable(keys);
    notifyListeners();
  }

  Set<String> get selectedRowKeys => viewController.state.selectedRowKeys;

  void _syncScrollPositionAcrossTabs() {
    final nextTab = viewController.state.activeTab;
    if (nextTab == _lastActiveTab) return;
    final offset = verticalOffsetFor(_lastActiveTab);
    _verticalOffsets[nextTab] = offset;
    final nextController = _scrollControllers[nextTab];
    if (nextController != null && nextController.hasClients) {
      final position = nextController.position;
      nextController.jumpTo(
        offset.clamp(position.minScrollExtent, position.maxScrollExtent).toDouble(),
      );
    }
    _lastActiveTab = nextTab;
  }

  bool isSelected(String rowKey) => selectedRowKeys.contains(rowKey);

  ScrollController scrollControllerFor(SalesUnitsTab tab) =>
      _scrollControllers.putIfAbsent(tab, () {
        final controller = ScrollController(
          initialScrollOffset: _verticalOffsets[tab] ?? 0,
        );
        controller.addListener(() => _rememberOffset(tab, controller));
        return controller;
      });

  /// Compatibility accessor for callers that follow the active tab.
  ScrollController get scrollController =>
      scrollControllerFor(viewController.state.activeTab);

  double verticalOffsetFor(SalesUnitsTab tab) {
    final controller = _scrollControllers[tab];
    if (controller != null && controller.hasClients) {
      return controller.offset;
    }
    return _verticalOffsets[tab] ?? 0;
  }

  double get verticalOffset => verticalOffsetFor(viewController.state.activeTab);

  void restoreVerticalOffsetFor(SalesUnitsTab tab, double offset) {
    _verticalOffsets[tab] = offset;
    final controller = _scrollControllers[tab];
    if (controller == null || !controller.hasClients) return;
    final position = controller.position;
    controller.jumpTo(
      offset.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  void restoreVerticalOffset(double offset) =>
      restoreVerticalOffsetFor(viewController.state.activeTab, offset);

  void updateSelection(Set<Object> keys) {
    viewController.setSelectedRowKeys(
      keys.map((key) => key.toString()).toSet(),
    );
  }

  void _rememberOffset(SalesUnitsTab tab, ScrollController controller) {
    if (controller.hasClients) {
      _verticalOffsets[tab] = controller.offset;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    viewController.removeListener(_syncScrollPositionAcrossTabs);
    for (final controller in _scrollControllers.values) {
      controller.dispose();
    }
    _scrollControllers.clear();
    _verticalOffsets.clear();
    _visibleRowKeys.clear();
    super.dispose();
  }
}
