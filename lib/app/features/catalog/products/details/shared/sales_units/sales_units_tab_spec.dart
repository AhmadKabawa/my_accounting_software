import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'sales_units_column_set.dart';
import 'sales_units_control_state.dart';

enum SalesUnitsToolbarControl { viewMode, generate, primaryAction }

/// Per-tab behavior. The shell keeps each toolbar slot in place.
class SalesUnitsTabSpec<T> {
  const SalesUnitsTabSpec({
    required this.tab,
    required this.titleKey,
    required this.columns,
    required this.viewModeControl,
    required this.generateControl,
    required this.primaryActionControl,
    this.primaryActionLabelKey,
  });

  final SalesUnitsTab tab;
  final AppKey titleKey;
  final SalesUnitsColumnSet<T> columns;
  final SalesUnitsControlState viewModeControl;
  final SalesUnitsControlState generateControl;
  final SalesUnitsControlState primaryActionControl;
  final AppKey? primaryActionLabelKey;

  SalesUnitsControlState control(SalesUnitsToolbarControl control) =>
      switch (control) {
        SalesUnitsToolbarControl.viewMode => viewModeControl,
        SalesUnitsToolbarControl.generate => generateControl,
        SalesUnitsToolbarControl.primaryAction => primaryActionControl,
      };
}
