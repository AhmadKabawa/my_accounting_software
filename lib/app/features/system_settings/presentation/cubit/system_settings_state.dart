import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting.dart';

enum SystemSettingsStatus { initial, loading, ready, failed }

class SystemSettingsState extends Equatable {
  const SystemSettingsState({
    this.status = SystemSettingsStatus.initial,
    this.settings = const [],
    this.failure,
    this.actionFailure,
    this.saving = false,
  });

  final SystemSettingsStatus status;
  final List<SystemSetting> settings;
  final Failure? failure;
  final Failure? actionFailure;
  final bool saving;

  SystemSettingsState copyWith({
    SystemSettingsStatus? status,
    List<SystemSetting>? settings,
    Failure? failure,
    Failure? actionFailure,
    bool? saving,
    bool clearFailure = false,
    bool clearActionFailure = false,
  }) => SystemSettingsState(
    status: status ?? this.status,
    saving: saving ?? this.saving,
    settings: settings ?? this.settings,
    failure: clearFailure ? null : failure ?? this.failure,
    actionFailure: clearActionFailure
        ? null
        : actionFailure ?? this.actionFailure,
  );

  @override
  List<Object?> get props => [status, settings, failure, actionFailure, saving];
}
