import 'package:equatable/equatable.dart';

import 'label_spec.dart';

/// Immutable collection of label definitions and requested copies.
final class LabelBatch extends Equatable {
  LabelBatch({required List<LabelSpec> labels, this.copies = 1})
    : labels = List.unmodifiable(labels);

  final List<LabelSpec> labels;
  final int copies;

  /// Repeats the complete batch in order for each requested copy.
  List<LabelSpec> get expanded => List.unmodifiable([
    for (var copy = 0; copy < copies; copy++)
      for (final label in labels) label,
  ]);

  /// Number of physical labels requested.
  int get total => labels.length * copies;

  /// Returns the first validation issue, or [LabelBatchIssue.none].
  LabelBatchIssue validate() {
    if (copies < 1 || copies > LabelLimits.maxCopies) {
      return LabelBatchIssue.invalidCopies;
    }
    if (labels.isEmpty) return LabelBatchIssue.empty;
    if (total > LabelLimits.maxTotal) return LabelBatchIssue.overTotal;
    return LabelBatchIssue.none;
  }

  @override
  List<Object?> get props => [labels, copies];
}

/// Central limits for label copies and total dispatch size.
abstract final class LabelLimits {
  static const int maxCopies = 50;
  static const int maxTotal = 500;
}

/// Validation result for a label batch.
enum LabelBatchIssue { none, invalidCopies, empty, overTotal }
