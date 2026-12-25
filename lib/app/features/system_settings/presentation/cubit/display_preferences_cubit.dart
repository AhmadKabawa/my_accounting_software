import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../../domain/entity/display_preferences.dart';
import '../../domain/repositories/display_preferences_repository.dart';

class DisplayPreferencesState extends Equatable {
  const DisplayPreferencesState({
    this.saved,
    this.draft,
    this.policy = const {},
    this.busy = false,
    this.failure,
  });
  final DisplayPreferences? saved, draft;
  final Map<String, String> policy;
  final bool busy;
  final Failure? failure;
  bool get dirty => draft != saved;
  bool get canSwap => !busy && !dirty && saved?.secondary != null;
  @override
  List<Object?> get props => [saved, draft, policy, busy, failure];
}

class DisplayPreferencesCubit extends Cubit<DisplayPreferencesState> {
  DisplayPreferencesCubit(this.repository, this._branch, this.canManage)
    : super(const DisplayPreferencesState());
  final DisplayPreferencesRepository repository;
  int? _branch;
  int _scopeRevision = 0;
  Future<Object?>? _pendingWrite;
  final bool Function() canManage;

  Future<void> load() async {
    if (state.busy || isClosed) return;
    await _reload();
  }

  Future<void> selectScope({required bool ready, required int? branch}) async {
    if (isClosed) return;
    _branch = branch;
    if (!ready) {
      _scopeRevision++;
      emit(const DisplayPreferencesState());
      return;
    }
    await _reload();
  }

  Future<void> _reload() async {
    final revision = ++_scopeRevision;
    emit(const DisplayPreferencesState(busy: true));
    await _pendingWrite;
    if (isClosed || revision != _scopeRevision) return;
    final prefs = await repository.load(_branch);
    if (isClosed || revision != _scopeRevision) return;
    final policy = await repository.loadPolicy();
    if (isClosed || revision != _scopeRevision) return;
    prefs.fold(
      (failure) => emit(DisplayPreferencesState(failure: failure)),
      (value) => policy.fold(
        (failure) => emit(
          DisplayPreferencesState(saved: value, draft: value, failure: failure),
        ),
        (rows) => emit(
          DisplayPreferencesState(saved: value, draft: value, policy: rows),
        ),
      ),
    );
  }

  void edit(DisplayPreferences draft) {
    if (state.busy || isClosed) return;
    emit(
      DisplayPreferencesState(
        saved: state.saved,
        draft: draft,
        policy: state.policy,
      ),
    );
  }

  Future<void> save() async {
    final draft = state.draft;
    if (state.busy || draft == null || !draft.valid || !state.dirty || isClosed) {
      return;
    }
    await _save(draft, draftOnFailure: draft);
  }

  Future<Failure?> swap() async {
    final saved = state.saved;
    if (!state.canSwap || saved == null || isClosed) return null;
    return _save(saved.swapped(), draftOnFailure: saved);
  }

  Future<Failure?> _save(
    DisplayPreferences draft, {
    required DisplayPreferences draftOnFailure,
  }) async {
    final revision = _scopeRevision;
    emit(
      DisplayPreferencesState(
        saved: state.saved,
        draft: draft,
        policy: state.policy,
        busy: true,
      ),
    );
    final request = repository.save(draft, _branch);
    _pendingWrite = request;
    final result = await request;
    if (identical(_pendingWrite, request)) _pendingWrite = null;
    if (isClosed || revision != _scopeRevision) return null;
    return result.fold(
      (failure) {
        emit(
          DisplayPreferencesState(
            saved: state.saved,
            draft: draftOnFailure,
            policy: state.policy,
            failure: failure,
          ),
        );
        return failure;
      },
      (value) {
        emit(
          DisplayPreferencesState(
            saved: value,
            draft: value,
            policy: state.policy,
          ),
        );
        return null;
      },
    );
  }

  Future<void> saveSide(String operation, String side) async {
    if (state.busy ||
        isClosed ||
        !state.policy.containsKey(operation) ||
        !canManage()) {
      return;
    }
    final revision = _scopeRevision;
    emit(
      DisplayPreferencesState(
        saved: state.saved,
        draft: state.draft,
        policy: state.policy,
        busy: true,
      ),
    );
    final request = repository.savePolicy(operation, side);
    _pendingWrite = request;
    final result = await request;
    if (identical(_pendingWrite, request)) _pendingWrite = null;
    if (isClosed || revision != _scopeRevision) return;
    result.fold(
      (failure) => emit(
        DisplayPreferencesState(
          saved: state.saved,
          draft: state.draft,
          policy: state.policy,
          failure: failure,
        ),
      ),
      (value) => emit(
        DisplayPreferencesState(
          saved: state.saved,
          draft: state.draft,
          policy: value,
        ),
      ),
    );
  }
}
