import 'dart:async';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/opening_command.dart';
import '../domain/opening_models.dart';
import '../domain/opening_repository.dart';
import 'opening_access.dart';
import 'opening_draft.dart';

import 'opening_state.dart';

export 'opening_state.dart';

class OpeningCubit extends Cubit<OpeningState> {
  OpeningCubit(this.repo, this.scope, {OpeningWriter? writer})
    : _writer = writer,
      super(const OpeningState(OpeningStep.stock, OpeningOperation.idle, 0));

  final OpeningRepository repo;
  final OpeningScope scope;
  final OpeningWriter? _writer;
  final _drafts = <OpeningStep, OpeningDraft>{};
  final _lookups = <OpeningStep, OpeningLookups>{};
  final _variants = <int, List<OpeningVariant>>{};
  final _reads = <Object, OpeningRead>{};
  final _failures = <Object, Failure>{};
  final _errors = <OpeningStep, Set<OpeningField>>{};
  final _locked = <Object>{};
  bool _active = true;
  int _epoch = 0;
  OpeningCommand? preview, lastCommand;
  OpeningReadiness? readiness;
  DateTime? readAt;
  int? reviewBranch;
  bool signing = false;
  bool? signoffSuccess;
  Failure? signoffFailure;
  bool get canSetPolicy =>
      !isClosed &&
      allows(OpeningStep.readiness) &&
      scope.settings &&
      scope.operates(reviewBranch) &&
      repo is OpeningSignoff;
  bool get canApprove => canSetPolicy && scope.accounting && scope.canOperate;
  Future<void> changeScope(bool scoped) async {
    if (signing || loading(OpeningStep.readiness)) return;
    reviewBranch = scoped ? scope.branch : null;
    signoffSuccess = null;
    signoffFailure = null;
    await load(OpeningStep.readiness);
  }

  Future<void> signoff(
    OpeningReadiness seen, {
    bool? policy,
    Set<int> checks = const {},
    String reference = '',
  }) async {
    const key = OpeningStep.readiness;
    if (signing ||
        loading(key) ||
        !identical(readiness, seen) ||
        !canSetPolicy ||
        seen.branch != reviewBranch)
      return;
    final text = reference.trim();
    final snapshot = seen.snapshot;
    if (policy == null &&
        (!canApprove ||
            snapshot == null ||
            snapshot.isEmpty ||
            !checks.containsAll([0, 1, 2]) ||
            text.isEmpty ||
            text.runes.length > 500))
      return;
    if (policy == true && seen.ready != true) return;
    signing = true;
    signoffSuccess = null;
    signoffFailure = null;
    _update();
    try {
      final writer = repo as OpeningSignoff;
      if (policy != null) {
        await writer.policy(reviewBranch, policy);
      } else {
        await writer.approve(reviewBranch, snapshot!, text);
      }
      signoffSuccess = true;
    } catch (e) {
      signoffSuccess = false;
      if (e is Failure) signoffFailure = e;
    } finally {
      signing = false;
      readiness = null;
      if (!isClosed && _active) await load(key);
    }
  }

  OpeningStep get step => state.step;
  OpeningOperation get operation => state.operation;
  bool get busy => state.busy;
  bool get unresolved => state.unresolved;
  bool get dirty =>
      busy || unresolved || _drafts.values.any((draft) => draft.dirty);
  bool get postingAvailable => _writer != null;
  bool allows(OpeningStep step) => _active && scope.steps.contains(step);
  OpeningDraft get draft => _drafts.putIfAbsent(step, OpeningDraft.new);
  OpeningLookups? get lookups => _lookups[step];
  List<OpeningVariant>? variants(int id) => _variants[id];
  Failure? failure(Object key) => _failures[key];
  bool loading(Object key) => _reads.containsKey(key);
  Set<OpeningField> errors(OpeningStep step) => _errors[step] ?? const {};

  void _update({OpeningStep? step, OpeningOperation? operation}) {
    if (!isClosed) {
      emit(
        OpeningState(
          step ?? this.step,
          operation ?? this.operation,
          state.revision + 1,
        ),
      );
    }
  }

  void start() {
    if (!allows(step) && scope.steps.isNotEmpty)
      _update(step: scope.steps.first);
    unawaited(load(step));
    if (step != OpeningStep.readiness) unawaited(load(OpeningStep.readiness));
  }

  void suspend() {
    if (!_active) return;
    _active = false;
    _epoch++;
    for (final read in _reads.values) {
      read.cancel();
    }
    _reads.clear();
    preview = null;
    _update(operation: busy ? OpeningOperation.unknown : null);
  }

  void resume() {
    if (_active || isClosed) return;
    _active = true;
    start();
    final product = step == OpeningStep.stock ? draft.productId : null;
    if (product != null) unawaited(loadVariants(product));
    _update();
  }

  Future<void> goTo(OpeningStep next) async {
    if (busy || !_active) return;
    preview = null;
    _update(step: next);
    if (!_lookups.containsKey(next) &&
        !(next == OpeningStep.readiness && readiness != null)) {
      await load(next);
    }
  }

  Future<void> load(OpeningStep step) async {
    if (!allows(step)) return;
    if (step == OpeningStep.readiness) {
      if (signing || loading(step)) return;
      readiness = null;
      readAt = null;
      await _read<OpeningReadiness>(step, repo.readiness, (data) {
        if (data.branch != reviewBranch)
          throw const FormatException('Opening scope changed');
        readiness = data;
        readAt = DateTime.now();
      });
    } else {
      await _read(
        step,
        (read) => repo.lookups(step, scope.branch, read),
        (value) => _lookups[step] = value,
      );
    }
  }

  Future<void> loadVariants(int product) => _read(
    product,
    (read) => repo.variants(product, read),
    (value) => _variants[product] = value,
  );

  Future<void> _read<T>(
    Object key,
    Future<Either<Failure, T>> Function(OpeningRead) fetch,
    void Function(T) save,
  ) async {
    if (isClosed || !_active || _reads.containsKey(key)) return;
    final read = _reads[key] = OpeningRead(
      branch: key == OpeningStep.readiness ? reviewBranch : null,
    );
    _failures.remove(key);
    _update();
    try {
      final value = await fetch(read);
      if (_reads[key] == read && !isClosed && !read.cancelled) {
        value.fold((failure) => _failures[key] = failure, save);
      }
    } on Object {
      if (_reads[key] == read && !isClosed) {
        _failures[key] = const UnexpectedFailure();
      }
    } finally {
      if (_reads[key] == read) {
        _reads.remove(key);
        _update();
      }
      read.cancel();
    }
  }

  void edit(void Function(OpeningDraft) change, {OpeningField? field}) {
    if (busy || !allows(step)) return;
    change(draft);
    if (field != null) _errors[step]?.remove(field);
    preview = null;
    _update();
  }

  void chooseTarget(int? id) {
    if (busy || !allows(step) || draft.targetId == id) return;
    if (step == OpeningStep.stock) _reads.remove(draft.productId)?.cancel();
    edit((draft) {
      if (step == OpeningStep.stock && draft.targetId != null) {
        draft.productId = null;
        draft.stock.clear();
        draft.stockCurrencies.clear();
      }
      draft.targetId = id;
    }, field: OpeningField.target);
  }

  void chooseProduct(int? id) {
    if (busy || step != OpeningStep.stock || !allows(step)) return;
    if (id == draft.productId) return;
    _reads.remove(draft.productId)?.cancel();
    edit((draft) => draft.productId = id);
    if (id != null && allows(OpeningStep.stock) && !_variants.containsKey(id)) {
      unawaited(loadVariants(id));
    }
  }

  void clear({bool all = false}) {
    if (busy) return;
    if (all || step == OpeningStep.stock) {
      _reads.remove(_drafts[OpeningStep.stock]?.productId)?.cancel();
    }
    if (all) {
      _drafts.clear();
      _errors.clear();
    } else {
      _drafts.remove(step);
      _errors.remove(step);
    }
    preview = null;
    _update();
  }

  OpeningCommand? makePreview() {
    final data = lookups;
    if (busy || !allows(step) || data == null || failure(step) != null) {
      return null;
    }
    final checked = draft.check(step, data, scope.operates);
    _errors[step] = checked.errors;
    preview = checked.command;
    _update();
    return preview;
  }

  bool validateAdvance() =>
      !busy && (!allows(step) || !draft.dirty || makePreview() != null);

  bool canSubmit(OpeningCommand command) =>
      !isClosed &&
      postingAvailable &&
      !busy &&
      !unresolved &&
      identical(preview, command) &&
      allows(command.step) &&
      scope.operates(command.target.branchId) &&
      !command.keys.any(_locked.contains);

  Future<void> submit(OpeningCommand command) async {
    if (!canSubmit(command)) return;
    final epoch = _epoch;
    lastCommand = command;
    _update(operation: OpeningOperation.submitting);
    OpeningResult result;
    try {
      result = await _writer!(command);
    } on Object {
      result = OpeningResult.unknown;
    }
    if (isClosed || epoch != _epoch) return;
    preview = null;
    if (result == OpeningResult.posted || result == OpeningResult.duplicate) {
      _locked.addAll(command.keys);
    }
    if (result == OpeningResult.posted) _settled(command);
    _update(
      operation: switch (result) {
        OpeningResult.posted => OpeningOperation.posted,
        OpeningResult.duplicate => OpeningOperation.duplicate,
        OpeningResult.rejected => OpeningOperation.rejected,
        OpeningResult.unknown => OpeningOperation.unknown,
      },
    );
  }

  void _settled(OpeningCommand command) {
    _drafts.remove(command.step);
    readiness = null;
    readAt = null;
  }

  Future<void> reconcile() async {
    final command = lastCommand;
    if (command == null ||
        !unresolved ||
        !allows(command.step) ||
        !scope.operates(command.target.branchId)) {
      return;
    }
    final read = _reads[command] = OpeningRead();
    _update(operation: OpeningOperation.checking);
    var evidence = OpeningEvidence.inconclusive;
    try {
      evidence = await repo.evidence(command, read);
    } on Object {
      // No authorized evidence was obtained.
    }
    if (isClosed || read.cancelled) return;
    _reads.remove(command);
    read.cancel();
    if (evidence == OpeningEvidence.found) {
      _locked.addAll(command.keys);
      _settled(command);
    }
    _update(
      operation: switch (evidence) {
        OpeningEvidence.found => OpeningOperation.found,
        OpeningEvidence.partial => OpeningOperation.partial,
        OpeningEvidence.inconclusive => OpeningOperation.unknown,
      },
    );
  }

  @override
  Future<void> close() {
    for (final read in _reads.values) {
      read.cancel();
    }
    _reads.clear();
    return super.close();
  }
}
