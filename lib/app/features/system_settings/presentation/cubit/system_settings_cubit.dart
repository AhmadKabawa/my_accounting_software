import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  }) : _getSettings = getSettings,
       _getOpeningReadiness = getOpeningReadiness,
       _saveSetting = saveSetting,
       super(const SystemSettingsState());

  final GetSystemSettingsUseCase _getSettings;
  final GetOpeningReadinessUseCase _getOpeningReadiness;
  final SaveSystemSettingUseCase _saveSetting;

  Future<void> load() async {
    emit(state.copyWith(status: SystemSettingsStatus.loading, clearFailure: true));
    final result = await _getSettings(const SystemSettingsQuery());
    await _getOpeningReadiness(NoParams());
    if (isClosed) return;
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
    emit(state.copyWith(clearActionFailure: true));
    final result = await _saveSetting(draft);
    if (isClosed) return;
    if (result.isLeft()) {
      result.fold(
        (failure) => emit(state.copyWith(actionFailure: failure)),
        (_) {},
      );
      return;
    }
    await load();
  }
}
