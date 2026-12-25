import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../../domain/entity/display_preferences.dart';
import '../../domain/repositories/display_preferences_repository.dart';

class DisplayPreferencesState extends Equatable {
  const DisplayPreferencesState({
    this.saved, this.draft, this.policy = const {}, this.busy = false, this.failure,
  });
  final DisplayPreferences? saved, draft;
  final Map<String, String> policy;
  final bool busy;
  final Failure? failure;
  bool get dirty => draft != saved;
  @override
  List<Object?> get props => [saved, draft, policy, busy, failure];
}

class DisplayPreferencesCubit extends Cubit<DisplayPreferencesState> {
  DisplayPreferencesCubit(this.repository, this.branch, this.canManage)
    : super(const DisplayPreferencesState());
  final DisplayPreferencesRepository repository;
  final int? branch;
  final bool Function() canManage;

  Future<void> load() async {
    if (state.busy || isClosed) return;
    emit(const DisplayPreferencesState(busy: true));
    final prefs = await repository.load(branch);
    if (isClosed) return;
    final policy = await repository.loadPolicy();
    if (isClosed) return;
    prefs.fold(
      (failure) => emit(DisplayPreferencesState(failure: failure)),
      (value) => policy.fold(
        (failure) => emit(DisplayPreferencesState(saved: value, draft: value, failure: failure)),
        (rows) => emit(DisplayPreferencesState(saved: value, draft: value, policy: rows)),
      ),
    );
  }

  void edit(DisplayPreferences draft) {
    if (state.busy || isClosed) return;
    emit(DisplayPreferencesState(saved: state.saved, draft: draft, policy: state.policy));
  }

  Future<void> save() async {
    final draft = state.draft;
    if (state.busy || draft == null || !draft.valid || !state.dirty || isClosed) return;
    emit(DisplayPreferencesState(saved: state.saved, draft: draft, policy: state.policy, busy: true));
    final result = await repository.save(draft, branch);
    if (isClosed) return;
    result.fold(
      (failure) => emit(DisplayPreferencesState(saved: state.saved, draft: draft, policy: state.policy, failure: failure)),
      (value) => emit(DisplayPreferencesState(saved: value, draft: value, policy: state.policy)),
    );
  }

  Future<void> saveSide(String operation, String side) async {
    if (state.busy || isClosed || !state.policy.containsKey(operation) || !canManage()) return;
    emit(DisplayPreferencesState(saved: state.saved, draft: state.draft, policy: state.policy, busy: true));
    final result = await repository.savePolicy(operation, side);
    if (isClosed) return;
    result.fold(
      (failure) => emit(DisplayPreferencesState(saved: state.saved, draft: state.draft, policy: state.policy, failure: failure)),
      (value) => emit(DisplayPreferencesState(saved: state.saved, draft: state.draft, policy: value)),
    );
  }
}
