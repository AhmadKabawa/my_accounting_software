part of 'app_entity_picker.dart';

abstract final class AppEntityPickerTokens {
  /// Debounce for the picker search field.
  static const Duration searchDebounce = Duration(milliseconds: 300);

  /// Dismisses the scrim without affecting option contrast or hierarchy.
  static const double scrimOpacity = 0.32;

  /// Bottom-sheet height as a share of the available phone viewport.
  static const double phonePanelHeight = 0.88;

  /// Maximum panel height as a share of the available tablet viewport.
  static const double tabletPanelHeight = 0.60;

  /// Maximum panel height as a share of the available desktop viewport.
  static const double desktopPanelHeight = 0.72;

  /// Pointer travel threshold that distinguishes a drag from a tap.
  static const double touchSlop = 18.0;

  /// Minimum anchored panel height (tablet/desktop), in large-component rows.
  /// Prevents the panel from collapsing below its header and search bar.
  static const int minPanelRows = 5;
}
