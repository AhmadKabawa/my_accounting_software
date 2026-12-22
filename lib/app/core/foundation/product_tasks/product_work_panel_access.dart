import '../../access/cubit/access_cubit.dart';
import '../config/app_config.dart';

/// Release eligibility only; module permissions and server RLS remain mandatory.
abstract final class ProductWorkPanelAccess {
  static bool enabledFor(
    AccessState state, {
    bool enabled = AppConfig.productWorkPanel,
    bool allRoles = AppConfig.productWorkPanelAllRoles,
    String pilotRole = AppConfig.productWorkPanelPilotRole,
  }) =>
      enabled &&
      state.isReady &&
      (allRoles || state.snapshot!.roles.any((role) => role.code == pilotRole));
}
