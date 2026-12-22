import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums/app_component_size.dart';

/// Shared column categories; rendered at token-resolved pixel widths.
abstract final class SalesUnitsColumnWidths {
  static const identity = 4.0;
  static const compact = 2.0;
  static const standard = 3.0;
  static const narrow = 1.0;

  static AppComponentSize tokenFor(double category) => switch (category) {
    identity => AppComponentSize.tableColumnPrimaryMin,
    standard => AppComponentSize.tableColumnPrimaryMin,
    _ => AppComponentSize.tableColumnMin,
  };
}
