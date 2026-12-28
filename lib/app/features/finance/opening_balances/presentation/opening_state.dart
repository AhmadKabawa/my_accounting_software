import 'package:equatable/equatable.dart';

import '../domain/opening_models.dart';

enum OpeningOperation {
  idle,
  submitting,
  rejected,
  duplicate,
  posted,
  unknown,
  checking,
  found,
  partial,
}

final class OpeningState extends Equatable {
  const OpeningState(this.step, this.operation, this.revision);
  final OpeningStep step;
  final OpeningOperation operation;
  final int revision;

  bool get busy =>
      operation == OpeningOperation.submitting ||
      operation == OpeningOperation.checking;
  bool get unresolved =>
      operation == OpeningOperation.unknown ||
      operation == OpeningOperation.partial;

  @override
  List<Object> get props => [step, operation, revision];
}
