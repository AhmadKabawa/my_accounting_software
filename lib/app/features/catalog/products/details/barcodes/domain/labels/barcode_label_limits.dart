/// Output media supported by the barcode label workflow.
enum BarcodeLabelMedia { label, a4, roll }

/// Guardrails for user-requested label batches.
abstract final class BarcodeLabelLimits {
  static const int maxCopiesPerLabel = 50;
  static const int maxTotalLabels = 500;
}
