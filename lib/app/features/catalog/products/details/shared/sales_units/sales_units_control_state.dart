import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Explicit availability contract for a toolbar action or editable cell.
class SalesUnitsControlState {
  const SalesUnitsControlState.enabled()
      : enabled = true,
        disabledReasonKey = null;

  const SalesUnitsControlState.disabled(this.disabledReasonKey)
      : enabled = false;

  final bool enabled;
  final AppKey? disabledReasonKey;

  bool get hasDisabledReason => disabledReasonKey != null;
}
