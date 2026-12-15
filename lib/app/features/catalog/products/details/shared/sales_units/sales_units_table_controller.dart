import 'package:flutter/widgets.dart';
import 'sales_units_view_controller.dart';

/// Shared selection and vertical-scroll adapter for the single table host.
class SalesUnitsTableController {
  SalesUnitsTableController({
    required this.viewController,
    ScrollController? scrollController,
  }) : scrollController = scrollController ?? ScrollController() {
    this.scrollController.addListener(_rememberOffset);
  }

  final SalesUnitsViewController viewController;
  final ScrollController scrollController;
  double _verticalOffset = 0;

  Set<String> get selectedRowKeys => viewController.state.selectedRowKeys;

  bool isSelected(String rowKey) => selectedRowKeys.contains(rowKey);

  void updateSelection(Set<Object> keys) {
    viewController.setSelectedRowKeys(
      keys.map((key) => key.toString()).toSet(),
    );
  }

  double get verticalOffset => scrollController.hasClients
      ? scrollController.offset
      : _verticalOffset;

  void restoreVerticalOffset(double offset) {
    _verticalOffset = offset;
    if (!scrollController.hasClients) return;
    final position = scrollController.position;
    scrollController.jumpTo(
      offset.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }

  void _rememberOffset() {
    if (scrollController.hasClients) {
      _verticalOffset = scrollController.offset;
    }
  }

  void dispose() {
    scrollController
      ..removeListener(_rememberOffset)
      ..dispose();
  }
}
