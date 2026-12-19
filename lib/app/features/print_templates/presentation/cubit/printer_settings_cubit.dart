import 'dart:developer' as developer;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

enum PrinterSettingsLoadStatus { initial, loading, ready, failed }

enum PrinterSettingsFailure {
  deviceDiscovery,
  settingsRead,
  invalidSettings,
  settingsWrite,
  settingsReset,
}

enum PrinterSettingsAction { none, saved, reset }

final class PrinterSettingsState extends Equatable {
  const PrinterSettingsState({
    this.status = PrinterSettingsLoadStatus.initial,
    this.role = PrinterRole.label,
    this.devices,
    this.settings,
    this.failure,
    this.actionFailure,
    this.action = PrinterSettingsAction.none,
    this.saving = false,
  });

  final PrinterSettingsLoadStatus status;
  final PrinterRole role;
  final PrinterDeviceSnapshot? devices;
  final PrinterRoleSettings? settings;
  final PrinterSettingsFailure? failure;
  final PrinterSettingsFailure? actionFailure;
  final PrinterSettingsAction action;
  final bool saving;

  PrinterSettingsState copyWith({
    PrinterSettingsLoadStatus? status,
    PrinterRole? role,
    PrinterDeviceSnapshot? devices,
    PrinterRoleSettings? settings,
    PrinterSettingsFailure? failure,
    PrinterSettingsFailure? actionFailure,
    PrinterSettingsAction? action,
    bool? saving,
    bool clearFailure = false,
    bool clearActionFailure = false,
    bool clearSettings = false,
    bool clearDevices = false,
  }) => PrinterSettingsState(
    status: status ?? this.status,
    role: role ?? this.role,
    devices: clearDevices ? null : devices ?? this.devices,
    settings: clearSettings ? null : settings ?? this.settings,
    failure: clearFailure ? null : failure ?? this.failure,
    actionFailure: clearActionFailure
        ? null
        : actionFailure ?? this.actionFailure,
    action: action ?? this.action,
    saving: saving ?? this.saving,
  );

  @override
  List<Object?> get props => [
    status,
    role,
    devices,
    settings,
    failure,
    actionFailure,
    action,
    saving,
  ];
}

/// Owns device discovery and per-role printer settings persistence.
final class PrinterSettingsCubit extends Cubit<PrinterSettingsState> {
  PrinterSettingsCubit({
    required Future<PrinterDeviceSnapshot> Function() loadDevices,
    required PrintDocumentService service,
  }) : _loadDevices = loadDevices,
       _service = service,
       super(const PrinterSettingsState());

  final Future<PrinterDeviceSnapshot> Function() _loadDevices;
  final PrintDocumentService _service;
  int _requestSequence = 0;

  Future<void> load() async {
    final request = ++_requestSequence;
    emit(state.copyWith(
      status: PrinterSettingsLoadStatus.loading,
      clearFailure: true,
      clearActionFailure: true,
      clearSettings: true,
      clearDevices: true,
      action: PrinterSettingsAction.none,
    ));

    final PrinterDeviceSnapshot devices;
    try {
      devices = await _loadDevices();
    } on Object catch (error, stackTrace) {
      _logFailure('device discovery', error, stackTrace);
      if (!isClosed && request == _requestSequence) {
        emit(state.copyWith(
          status: PrinterSettingsLoadStatus.failed,
          failure: PrinterSettingsFailure.deviceDiscovery,
        ));
      }
      return;
    }
    if (isClosed || request != _requestSequence) return;

    final PrinterRoleSettings settings;
    try {
      settings = await _service.settingsForRole(state.role);
    } on Object catch (error, stackTrace) {
      _logFailure('settings read', error, stackTrace);
      if (!isClosed && request == _requestSequence) {
        emit(state.copyWith(
          status: PrinterSettingsLoadStatus.failed,
          devices: devices,
          failure: PrinterSettingsFailure.settingsRead,
        ));
      }
      return;
    }
    if (isClosed || request != _requestSequence) return;
    emit(state.copyWith(
      status: PrinterSettingsLoadStatus.ready,
      devices: devices,
      settings: settings,
      clearFailure: true,
      clearSettings: false,
    ));
  }

  Future<void> selectRole(PrinterRole role) async {
    if (isClosed || state.devices == null || role == state.role) return;
    final request = ++_requestSequence;
    emit(state.copyWith(
      role: role,
      status: PrinterSettingsLoadStatus.loading,
      clearFailure: true,
      clearActionFailure: true,
      action: PrinterSettingsAction.none,
      clearSettings: true,
    ));
    try {
      final settings = await _service.settingsForRole(role);
      if (isClosed || request != _requestSequence) return;
      emit(state.copyWith(
        status: PrinterSettingsLoadStatus.ready,
        settings: settings,
        clearFailure: true,
      ));
    } on Object catch (error, stackTrace) {
      _logFailure('settings read for ${role.name}', error, stackTrace);
      if (isClosed || request != _requestSequence) return;
      emit(state.copyWith(
        status: PrinterSettingsLoadStatus.failed,
        failure: PrinterSettingsFailure.settingsRead,
      ));
    }
  }

  PrinterSettingsValidationError? validate(PrinterRoleSettings settings) {
    final devices = state.devices;
    if (devices == null) {
      return PrinterSettingsValidationError.deviceSnapshotUnavailable;
    }
    return PrinterSettingsValidator.validate(
      settings,
      supportsSystemDialog: devices.supportsSystemDialog,
      availablePorts: devices.ports,
      availablePrinters: devices.printers,
      webSerialAvailable: devices.webSerialAvailable,
    );
  }

  Future<bool> save(PrinterRoleSettings settings) async {
    if (isClosed || state.saving) return false;
    if (validate(settings) != null) {
      emit(state.copyWith(
        actionFailure: PrinterSettingsFailure.invalidSettings,
        action: PrinterSettingsAction.none,
      ));
      return false;
    }
    emit(state.copyWith(
      saving: true,
      clearActionFailure: true,
      action: PrinterSettingsAction.none,
    ));
    try {
      await _service.settingsStore.write(state.role, settings);
      if (isClosed) return false;
      emit(state.copyWith(
        settings: settings,
        saving: false,
        action: PrinterSettingsAction.saved,
        clearActionFailure: true,
      ));
      return true;
    } on Object catch (error, stackTrace) {
      _logFailure('settings write', error, stackTrace);
      if (!isClosed) {
        emit(state.copyWith(
          saving: false,
          actionFailure: PrinterSettingsFailure.settingsWrite,
          action: PrinterSettingsAction.none,
        ));
      }
      return false;
    }
  }

  Future<bool> reset() async {
    if (isClosed || state.saving) return false;
    emit(state.copyWith(
      saving: true,
      clearActionFailure: true,
      action: PrinterSettingsAction.none,
    ));
    try {
      await _service.settingsStore.delete(state.role);
      final settings = await _service.settingsForRole(state.role);
      if (isClosed) return false;
      emit(state.copyWith(
        settings: settings,
        saving: false,
        action: PrinterSettingsAction.reset,
        clearActionFailure: true,
      ));
      return true;
    } on Object catch (error, stackTrace) {
      _logFailure('settings reset', error, stackTrace);
      if (!isClosed) {
        emit(state.copyWith(
          saving: false,
          actionFailure: PrinterSettingsFailure.settingsReset,
          action: PrinterSettingsAction.none,
        ));
      }
      return false;
    }
  }

  void _logFailure(String operation, Object error, StackTrace stackTrace) {
    developer.log(
      'Printer settings $operation failed.',
      name: 'print.settings',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
