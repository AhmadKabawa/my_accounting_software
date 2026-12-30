import '../../domain/repositories/discount_caps.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_settings_query.dart';
import 'package:accounting_software/app/features/system_settings/domain/usecase/get_opening_readiness_use_case.dart';
import 'package:accounting_software/app/features/system_settings/domain/usecase/get_system_settings_use_case.dart';
import 'package:accounting_software/app/features/system_settings/domain/usecase/save_system_setting_use_case.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/system_settings_state.dart';

class SystemSettingsCubit extends Cubit<SystemSettingsState> {
  SystemSettingsCubit({
    required GetSystemSettingsUseCase getSettings,
    required GetOpeningReadinessUseCase getOpeningReadiness,
    required SaveSystemSettingUseCase saveSetting,
    required this.canRead,
    required this.canManage,
    this.changeCap,
  }) : _getSettings = getSettings,
       _getOpeningReadiness = getOpeningReadiness,
       _saveSetting = saveSetting,
       super(const SystemSettingsState());

  final bool Function() canRead;
  final bool Function() canManage;
  final ChangeDiscountCap? changeCap;
  Future<void> saveCap(int? branch, String? input) async {
    if (isClosed || state.saving || changeCap == null) return;
    emit(state.copyWith(saving: true, clearActionFailure: true));
    Failure? error;
    try {
      await changeCap!(branch, input);
    } catch (e) {
      error = e is Failure ? e : const UnexpectedFailure();
    }
    if (!isClosed) await load();
    if (!isClosed) emit(state.copyWith(saving: false, actionFailure: error));
  }

  int _loadSequence = 0;
  final GetSystemSettingsUseCase _getSettings;
  final GetOpeningReadinessUseCase _getOpeningReadiness;
  final SaveSystemSettingUseCase _saveSetting;

  Future<void> load() async {
    final request = ++_loadSequence;
    if (!canRead()) {
      emit(
        const SystemSettingsState(
          status: SystemSettingsStatus.failed,
          failure: PermissionFailure(),
        ),
      );
      return;
    }
    emit(
      state.copyWith(status: SystemSettingsStatus.loading, clearFailure: true),
    );
    final result = await _getSettings(const SystemSettingsQuery());
    if (isClosed || request != _loadSequence) return;
    if (canManage()) await _getOpeningReadiness(NoParams());
    if (isClosed || request != _loadSequence) return;
    result.fold(
      (failure) => emit(
        state.copyWith(status: SystemSettingsStatus.failed, failure: failure),
      ),
      (settings) => emit(
        state.copyWith(
          status: SystemSettingsStatus.ready,
          settings: settings,
          clearFailure: true,
        ),
      ),
    );
  }

  Future<void> save(SystemSettingDraft draft) async {
    if (state.saving || isClosed) return;
    if (!canRead() || !canManage()) {
      emit(state.copyWith(actionFailure: const PermissionFailure()));
      return;
    }
    emit(state.copyWith(saving: true, clearActionFailure: true));
    final result = await _saveSetting(draft);
    if (isClosed) return;
    if (result.isLeft()) {
      result.fold(
        (failure) =>
            emit(state.copyWith(actionFailure: failure, saving: false)),
        (_) {},
      );
      return;
    }
    await load();
    if (!isClosed) emit(state.copyWith(saving: false));
  }
}
