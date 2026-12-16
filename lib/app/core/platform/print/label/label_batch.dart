import 'label_spec.dart';

/// Immutable collection of label definitions and requested copies.
final class LabelBatch {
  LabelBatch({required List<LabelSpec> labels, this.copies = 1})
    : labels = List.unmodifiable(labels);

  final List<LabelSpec> labels;
  final int copies;

  /// Labels expanded in dispatch order after successful validation.
  List<LabelSpec> get expanded => List.unmodifiable([
    for (final label in labels)
      for (var copy = 0; copy < copies; copy++) label,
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
}

/// Central limits for label copies and total dispatch size.
abstract final class LabelLimits {
  static const int maxCopies = 50;
  static const int maxTotal = 500;
}

/// Validation result for a label batch.
enum LabelBatchIssue { none, invalidCopies, empty, overTotal }
