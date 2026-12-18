import 'package:flutter/widgets.dart';
import 'sales_units_view_controller.dart';
import 'sales_units_query.dart';

/// Shares selection and the filtered row keys; the page owns vertical scrolling.
class SalesUnitsTableController extends ChangeNotifier {
  SalesUnitsTableController({required this.viewController});

  final SalesUnitsViewController viewController;
  final Map<SalesUnitsTab, Set<String>> _visibleRowKeys = {};
  bool _disposed = false;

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

  bool isSelected(String rowKey) => selectedRowKeys.contains(rowKey);

  void updateSelection(Set<Object> keys) {
    viewController.setSelectedRowKeys(
      keys.map((key) => key.toString()).toSet(),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _visibleRowKeys.clear();
    super.dispose();
  }
}
